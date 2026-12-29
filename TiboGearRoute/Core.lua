local _, ns = ...

-- Gathers what Route.Build needs and runs it, a few milliseconds per frame:
--   1. once: every equippable item with a source (Sources.lua);
--   2. per spec, weapon setup and level: whether you can ever wear it and its
--      score (but of what asks for more than the last level planned), both from Forever Leveling BiS's API (ScoreItem scores with the
--      weights of your current level, so steps past that weight bracket are
--      marked provisional; a twink's set is scored by those of its level: Twink.lua);
--   3. the route, from what you wear now to as far ahead as the settings say;
--      with auctionMissed, also the upgrades a price cap leaves out now and
--      in the next levels (Route.Missed, Route.MissedAhead, Core.result.missed); and always those the levels rule
--      (minLast) skips now (Route.Build's second list, Core.result.skipped),
--      which the window lists with showSkipped. For a character with a twink's
--      goal (Core.Twink), instead, the final set at that level (Route.Set), with
--      the player's picks in it (Core.Swaps),
--      its item sets' bonuses counted, each piece with its best enchant (Enchants.lua): the tolerances, the
--      levels rules and how early a quest or a boss counts don't apply;
--   4. while something shows them (Core.WantsOffers), what the auction house
--      has now for the first spec line, whatever its price (Route.Offers,
--      Core.result.offers): the route is the same with or without them.
-- Settings are saved for the account in TiboGearRouteDB; so is a dump of the
-- last run (ns.db.debug), to read from the SavedVariables file, with the
-- session's measures in its `timing` (Measure.lua). ns.db is
-- that table seen through "whose settings": a character may keep its own
-- copy of the bar's filters and the panel's settings (Core.OWN) in
-- TiboGearRouteDB.chars[name]:
--   own        true: this character uses its own copy (nil: the account's)
--   settings   the copy, key -> value, kept when `own` turns off
-- and its last route (Others.lua).
-- License: GPL-3.0-or-later.

local Core = {}
ns.Core = Core

local Measure = ns.Measure
-- (the calls the dump times: Measure.lua)
local Scores = Measure.Proxy("Scores", TiboHub.Scores, { "Score", "Gain", "SpecLines", "Signature" })
local L = ns.L

-- Which sources count and how eagerly to swap: the window's bar of filters
-- (UI.FILTERS) and its settings panel (Settings.KEYS) change them; the rest
-- is where things were left.
Core.DEFAULTS = {
    quests = true,        -- quest rewards
    worldQuests = true,   -- ...those of quests outside dungeons
    dungeonQuests = true, -- ...those of dungeon quests too
    dungeons = true,      -- dungeon loot
    trash = true,         -- ...that of a dungeon's ordinary enemies too
    worldDrops = true,    -- what the open world's elites, rares and bosses drop
    dungeonsOff = {},     -- dungeon name -> true: leave its loot and quests out
    vendors = false,      -- vendor gear:
    vendorOrdinary = true,      -- ...common gear, for money
    vendorLimited = true,       -- ...merchants' better stock (often limited), for money
    vendorReputation = false,   -- ...faction quartermasters'
    vendorBattleground = false, -- ...battleground supply officers'
    vendorPvP = false,          -- ...the PvP halls' (rank gear)
    questClass = true,      -- class quests
    questRep = "have",      -- quests that ask for reputation: "never", "have" (when you have it), "always"
    questProfession = true, -- quests that ask for a profession, when you have it at that skill
    questRepeatable = true, -- repeatable quests
    questRaid = false,      -- raid quests
    craftSkillAhead = 0,    -- "learnable" also covers recipes this many skill points above a character's skill
    jewelryTolerance = 15,  -- the tolerance for necks, rings and trinkets
    maxQuality = 4,         -- no item above this quality (2 uncommon, 3 rare, 4 epic)
    crafting = true,      -- crafted gear
    craftBy = "known",    -- ...made by: "known" (recipes any of your characters knows now),
                          -- "mine" (this character's professions, at any skill) or "anyone"
    craftLearnable = true, -- with "known": also recipes a character's skill is already high enough to learn
    craftObtainable = true, -- ...only those a trainer teaches, or whose pattern a vendor or the auction house has
    tolerance = 15,       -- hold an item while the best you can get is within this % of it
    weaponTolerance = 15, -- ...the same, for weapons, shields and off-hand items
    minLast = 3,          -- skip an item that a better one would replace within this many levels
    slotsOff = {},        -- slot group key -> true: leave the slot out of the route
    view = "level",       -- the list grouped by "level", "slot", "source" or "dungeon"
    range = "all",        -- the levels listed: "all", "now" or "soon" (the next five)
    folded = {},          -- list header key -> true: folded
    filtersFolded = false, -- the window's bar of filters folded away (its header's Filters button)
    advancedOpen = false, -- the bar's More line open (slots, best quality, armor type)
    settingsOpen = "swapping", -- the settings section that is open ("look": the Look card; "": none)
    showScores = false,   -- scores beside the items
    multiSpec = false,    -- several specs at once: a route for each, as one list
    specMix = "each",     -- ...or, "average", one route for them all by their mean scores (Average)
    owned = true,         -- gear the character already has counts, from...
    ownedBags = true,     -- ...the bags
    ownedBank = true,     -- ...the bank, as it was the last time it was open
    auction = false,      -- the auction house as a source (the price addon's scans), its caps on crafts' costs too
    auctionLastScan = false, -- ...only what the last scan saw (its day)
    auctionMaxAge = 7,    -- ...else only what was seen there in the last N days
    auctionMaxPrice = 0,  -- ...and costs at most N gold (0: any price)
    auctionPerLevel = 0,  -- ...and at most N gold per level the item asks for (0: no such cap)
    auctionPerPoint = 0,  -- ...and at most N gold per score point it adds (0: no such cap)
    auctionPerUse = 0,    -- ...and at most N gold per level it would be worn (0: no such cap)
    auctionMissed = false, -- show what the price caps leave out at your level and in the next five
    auctionOnlyAlone = false, -- ...and only items no other source gives
    auctionMinLast = 0,   -- ...and that last N levels (when above minLast), crafts with a cost too
    auctionTab = true,    -- a tab of this addon's in the auction house's window (AuctionTab.lua)...
    auctionTabView = "route", -- ...showing what the "route" buys, or each slot's best "value" for sale
    auctionTabOrder = "value", -- ...sorted by "value" (gain for its price), "cheap" (gold per point) or "gain"
    auctionTabMaxPrice = 0, -- ...and at most N gold each there (0: any price; the route's caps are apart)
    auctionTabMinGain = 5, -- ...that improve at least N% what they replace
    auctionTabBudget = 0, -- ...ticking the best to buy with N gold in all (0: each slot's first)
    auctionHint = true,   -- a step from another source says its auction price too
    showSkipped = false,  -- show what the levels rule (minLast) skips at your level
    showPerPoint = false, -- a step with a price says what each score point it adds costs
    minimap = true,       -- the minimap button
    minimapAngle = 205,   -- ...and where on the minimap's edge it sits, in degrees
    minGain = 2,          -- ...and ignore swaps worth less than this many score points
    classArmor = true,    -- once your class's heavier armor unlocks, plan only that type
    questBelow = 2,       -- a quest counts from this many levels under its level
    dungeonBelow = 2,     -- a boss's loot counts from this many levels under the boss
    ahead = 60,           -- plan this many levels ahead
}

-- The settings a character may keep its own copy of: key -> true. UI.lua
-- (UI.FILTERS) and Settings.lua (Settings.KEYS but the minimap button) fill
-- it as they load; the rest is the account's.
Core.OWN = {}

local BUDGET_MS = 6   -- work per frame (at 60 frames a second a frame is 16)
local QUIET = 8        -- stop waiting for items after this many seconds without one being scored
local BATCH_WAIT = 2   -- seconds of arrivals gathered before they are scored and the route redrawn

-- Slot groups in display order, with their inventory slots.
Core.GROUPS = {
    { key = "HEAD", slots = { 1 } }, { key = "NECK", slots = { 2 } }, { key = "SHOULDER", slots = { 3 } },
    { key = "BACK", slots = { 15 } }, { key = "CHEST", slots = { 5 } }, { key = "WRIST", slots = { 9 } },
    { key = "HANDS", slots = { 10 } }, { key = "WAIST", slots = { 6 } }, { key = "LEGS", slots = { 7 } },
    { key = "FEET", slots = { 8 } }, { key = "FINGER", slots = { 11, 12 } }, { key = "TRINKET", slots = { 13, 14 } },
    { key = "MAINHAND", slots = { 16 } }, { key = "OFFHAND", slots = { 17 } }, { key = "RANGED", slots = { 18 } },
}

local ARMOR = {
    INVTYPE_HEAD = "HEAD", INVTYPE_NECK = "NECK", INVTYPE_SHOULDER = "SHOULDER", INVTYPE_CLOAK = "BACK",
    INVTYPE_CHEST = "CHEST", INVTYPE_ROBE = "CHEST", INVTYPE_WRIST = "WRIST", INVTYPE_HAND = "HANDS",
    INVTYPE_WAIST = "WAIST", INVTYPE_LEGS = "LEGS", INVTYPE_FEET = "FEET", INVTYPE_FINGER = "FINGER",
    INVTYPE_TRINKET = "TRINKET", INVTYPE_RANGED = "RANGED", INVTYPE_RANGEDRIGHT = "RANGED",
    INVTYPE_THROWN = "RANGED", INVTYPE_RELIC = "RANGED",
}
local HANDS = {
    INVTYPE_2HWEAPON = true, INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true,
    INVTYPE_WEAPONOFFHAND = true, INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true,
}

-- The groups an item of equip location `loc` can go in with weapon setup
-- `setup` (Forever Leveling BiS's: twohand, dualwield, shield, held, onehand):
-- main group, then the off hand for a one-hander of a dual wielder.
local function GroupsOf(loc, setup)
    if ARMOR[loc] then return ARMOR[loc] end
    if loc == "INVTYPE_2HWEAPON" then return setup == "twohand" and "MAINHAND" or nil end
    if setup == "twohand" then return nil end
    if loc == "INVTYPE_WEAPON" then return "MAINHAND", setup == "dualwield" and "OFFHAND" or nil end
    if loc == "INVTYPE_WEAPONMAINHAND" then return "MAINHAND" end
    if loc == "INVTYPE_WEAPONOFFHAND" then return setup == "dualwield" and "OFFHAND" or nil end
    if loc == "INVTYPE_SHIELD" or loc == "INVTYPE_HOLDABLE" then
        return (setup == "shield" or setup == "held") and "OFFHAND" or nil
    end
end
Core.GroupsOf = GroupsOf

local Instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local VariantInfo = Measure.Timed("GetItemInfo in VariantScore", Info) -- (timed for the dump)

---------------------------------------------------------------- the job

local driver = CreateFrame("Frame")
local job, deadline
local scanning = false -- (a scan under way: long, and no setting changes it, so a new run lets it end: Refresh)

-- Stops the job until the next frame once it has had its share of this one.
-- Outside the job (what it calls may be called from elsewhere) it does nothing.
local function Breathe()
    if not job then return end
    local now = debugprofilestop()
    if coroutine.running() ~= job then return end
    Measure.Breathe(now) -- (the stretch since the last one, for the dump)
    if now > deadline then coroutine.yield() end
end
ns.Route.Breathe, ns.Sources.Breathe = Breathe, Breathe

-- Says how far the job is, every few hundred: Core.progress in English for
-- the dump ("Scoring items", 1200 of 3000), Core.progressShown for the
-- window, from `shown`, a format string for the two numbers.
local function Progress(what, shown, i, n)
    if i % 200 ~= 0 and i ~= n then return end
    Core.progress = ("%s %d/%d"):format(what, i, n)
    Core.progressShown = shown:format(i, n)
    ns.UI.Progress()
end

local function Wait(seconds)
    local untilTime = GetTime() + seconds
    while GetTime() < untilTime do coroutine.yield() end
end

local function Step()
    local began = debugprofilestop()
    deadline = began + BUDGET_MS
    Measure.Resume(began)
    local ok, err = coroutine.resume(job)
    local now = debugprofilestop()
    Measure.Yielded(now, coroutine.status(job) == "suspended" and job or nil)
    -- (the longest share of a frame it took, ms: for the dump)
    if Core.timing then Core.timing.frame = math.max(Core.timing.frame or 0, now - began) end
    if ok and coroutine.status(job) ~= "dead" then return end
    job, scanning = nil, false
    driver:SetScript("OnUpdate", nil)
    if not ok then
        Core.status = "error"
        Core.error = tostring(err)
        Core.Dump()
        ns.UI.Update()
        geterrorhandler()(err)
    end
end

---------------------------------------------------------------- caches

-- Saved with the settings (ns.db.cache), each with what it was made for, and
-- dropped when that no longer matches:
--   scan: the IDs of the items with a source; for the game build, the
--     versions of the addons the sources come from and SCAN_FORMAT.
--   missing: IDs the game answered it doesn't have (QuestieDB lists items this
--     realm lacks; asking for them again each session takes minutes); for the
--     game build, forgotten after MISSING_DAYS, and an ID that loads after
--     all leaves it.
--   levels: the levels items ask for that QuestieDB has wrong, as the game
--     told them, so that a new session's first route has them; for the game build.
--   scores[character][spec line]: the answers of step 2; for the spec, weapon
--     setup, stat weights, BiS addon version, game build and the BiS settings
--     that change scores unseen (Scores.Signature: the level among them, as
--     some items' effects grow with it inside one weight bracket), and only
--     used after a sample of them still matches fresh answers (Canary), which
--     catches what the key can't see: what the class may wear changing with
--     level, BiS settings the signature lacks. Not kept where scores depend
--     on worn gear (hit caps at the level cap).
-- Refresh forgets this character's scores; /tgr reset forgets it all.

local MISSING_DAYS = 14
local CANARY = 60 -- cached answers checked against fresh ones
-- (in the scan's key: raised when the sources are read for more items than
-- before, as for the journal's shared loot, extra rewards, quest chains and open-world drops)
local SCAN_FORMAT = 3

-- The version of the addon behind `source` (an adapter: ns.Catalog,
-- ns.DungeonSource, TiboHub.Crafting...), as its TOC gives it.
local function Version(source)
    return source.Version() or "?"
end

local function GameBuild()
    return tostring((select(2, GetBuildInfo())))
end

local function Cache()
    if type(ns.db.cache) ~= "table" then ns.db.cache = {} end
    local c = ns.db.cache
    if type(c.scores) ~= "table" then c.scores = {} end
    return c
end

-- The levels items ask for by the game, where QuestieDB has another: item ID -> level.
local function Levels()
    local c = Cache()
    if type(c.levels) ~= "table" or type(c.levels.ids) ~= "table" or c.levels.build ~= GameBuild() then
        c.levels = { build = GameBuild(), ids = {} }
    end
    return c.levels.ids
end

-- The set of item IDs the game doesn't have.
local function Missing()
    local c = Cache()
    local m = c.missing
    if type(m) ~= "table" or type(m.ids) ~= "table" or m.build ~= GameBuild()
        or time() - (tonumber(m.at) or 0) > MISSING_DAYS * 86400 then
        m = { build = GameBuild(), at = time(), ids = {} }
        c.missing = m
    end
    return m.ids
end

---------------------------------------------------------------- 1. items

local items -- { { id, loc, armor } }: every equippable item with a source
local itemById = {}
local itemsWhole = false -- false: an optional addon's data wasn't in yet; scan again

local function Scan()
    scanning = true
    -- (kept local until the scan ends: a scan cancelled halfway must not count as whole)
    local whole = ns.Sources.Ready()
    -- (an addon installed but not loaded still has a version: whether it is there counts too)
    local has = ns.Sources.Has
    local key = table.concat({ SCAN_FORMAT, GameBuild(), Version(ns.Catalog), Version(ns.DungeonSource),
        Version(TiboHub.Crafting), tostring(has("catalog")), tostring(has("dungeons")), tostring(has("crafting")) }, "|")
    local list, seen = {}, {}
    local function Add(id, known)
        if seen[id] then return end
        seen[id] = true
        local _, _, _, loc, _, classId, subclassId = Instant(id)
        if loc and (ARMOR[loc] or HANDS[loc]) and (known or ns.Sources.Any(id)) then
            -- (armor: 1 cloth to 4 plate, for body armor; cloaks and jewelry have none)
            local armor = classId == 4 and loc ~= "INVTYPE_CLOAK" and subclassId >= 1 and subclassId <= 4
            list[#list + 1] = { id = id, loc = loc, armor = armor and subclassId or nil }
        end
    end
    local saved = Cache().scan
    if whole and type(saved) == "table" and saved.key == key and type(saved.ids) == "table" then
        for _, id in ipairs(saved.ids) do
            Add(id, true)
            Breathe()
        end
    else
        local ids = ns.Catalog.Ids() or {}
        for i, id in ipairs(ids) do
            Add(id)
            Progress("Scanning items", L["Scanning items %d/%d"], i, #ids)
            Breathe()
        end
        for id in pairs(ns.Sources.ExtraIds()) do Add(id) end
        Breathe()
        if whole then
            local ids2 = {}
            for i, item in ipairs(list) do ids2[i] = item.id end
            Cache().scan = { key = key, ids = ids2 }
        end
    end
    Breathe()
    items, itemsWhole, itemById = list, whole, {}
    for _, item in ipairs(list) do itemById[item.id] = item end
    scanning = false
end

-- The settings in use as a plain table, for a run's loops: ns.db asks whose
-- each one is on every read.
local function Settings()
    local out = { professions = ns.db.professions }
    for k in pairs(Core.DEFAULTS) do out[k] = ns.db[k] end
    return out
end

-- Whether the auction house's offers are to be worked out too: AuctionTab.lua
-- says, while its tab shows them.
function Core.WantsOffers() return false end
local offering = false -- (whether the last run, or the one under way, does)

-- Adds to `items` those the auction house is a source for (ns.db) and no
-- other addon knew a source for: on every run, since prices change with the
-- player's scans (the scan cache never holds them). The items come from
-- the item catalog's list of item IDs; without it only items with another
-- source are looked up. What it added stays for the session; Sources.Of filters it.
-- With the auction house off as a source it still finds the last scan's day
-- when "only my last scan" applies to recipe patterns (Sources.Of). With
-- `offering`, whatever the source's switch and the price cap say.
local function ScanAuction()
    Core.auction = nil
    local db = Settings()
    if offering then db.auction, db.auctionMaxPrice = true, 0 end
    db.anySighting = Core.Twink() ~= nil
    local patterns = db.auctionLastScan and db.crafting and db.craftBy == "known" and db.craftLearnable
        and db.craftObtainable
    if not ((db.auction or patterns) and ns.Sources.Has("auction")) then return end
    local all = ns.Catalog.Ids()
    if not all then
        all = {}
        for i, item in ipairs(items) do all[i] = item.id end
    end
    local ids, priced, lastScan, suffixes = ns.Sources.AuctionIds(all, db)
    if not db.auction then return end
    local added, sample = 0, {}
    for _, id in ipairs(ids) do
        Breathe()
        if not itemById[id] then
            local _, _, _, loc, _, classId, subclassId = Instant(id)
            if loc and (ARMOR[loc] or HANDS[loc]) then
                local armor = classId == 4 and loc ~= "INVTYPE_CLOAK" and subclassId >= 1 and subclassId <= 4
                local item = { id = id, loc = loc, armor = armor and subclassId or nil }
                items[#items + 1], itemById[id] = item, item
                added = added + 1
                if #sample < 10 then sample[#sample + 1] = id end
            end
        end
    end
    -- (the dump's: priced = with a price at all; passing = within the settings)
    -- (lastScanDaysAgo: the newest sighting, the day "last scan only" keeps)
    -- (suffixes: items seen with random suffixes, and how many of those; unreadable: the price addon's tables weren't)
    Core.auction = { priced = priced, passing = #ids, added = added, sample = sample, lastScanDaysAgo = lastScan,
        suffixes = suffixes }
end

---------------------------------------------------------------- 2. scores

-- Scores are kept per spec line: the BiS addon's main spec and the off specs
-- set up in its Settings, each a spec with its weapon setup and stat weights.
-- The route is for the line the player picked (ns.db.chars[name].specs; the
-- main spec when none is), or with ns.db.multiSpec for several lines: a
-- route for each by its own scores, shown as one list; with ns.db.specMix
-- "average", one route by their mean scores (Average).
-- The scores and spec lines are TiboHub.Scores'.
-- A level-up starts the scores over: the level is in Scores.Signature, part
-- of `sig`, since some items' scores grow with it even where the stat
-- weights stay the same.

local LATER = { later = true }

local function Ready()
    -- (the scores, and any one of the kinds of source)
    local has = ns.Sources.Has
    return has("scores") and (has("catalog") or has("dungeons") or has("crafting")) and ns.db and true or false
end

-- The spec lines now: { { key, number (the API's line; nil for the main
-- spec), spec, setup, label } }, the main spec first.
local function Lines()
    local out = {}
    for i, l in ipairs(Scores.SpecLines() or {}) do
        out[i] = { key = table.concat({ l.spec, tostring(l.setup), tostring(l.weights) }, ":"),
            number = i > 1 and i or nil, spec = l.spec, setup = l.setup, label = l.label or l.spec }
    end
    if not out[1] then
        local spec, setup = Scores.Spec()
        if spec then out[1] = { key = spec .. ":" .. tostring(setup) .. ":", spec = spec, setup = setup, label = spec } end
    end
    return out
end

local function Character()
    local chars = ns.db.chars
    if type(chars) ~= "table" then chars = {} ns.db.chars = chars end
    local name = UnitName("player")
    if type(chars[name]) ~= "table" then chars[name] = {} end
    if type(chars[name].specs) ~= "table" then chars[name].specs = {} end
    if type(chars[name].veto) ~= "table" then chars[name].veto = {} end
    if type(chars[name].bank) ~= "table" then chars[name].bank = {} end -- (gear links, as of the last visit)
    return chars[name]
end

-- Vetoes or accepts again an item for this character: a vetoed item is
-- never planned, whatever its source. `key`: an item ID, or "<item ID>:<suffix>"
-- for the item with one random suffix (a bonus ID) only.
function Core.Veto(key, on)
    Character().veto[key] = on or nil
end

-- This character's vetoed items: key (Core.Veto's) -> true.
function Core.Vetoed()
    return ns.db and Character().veto or {}
end

-- The lines the route is for, of `lines`: the ticked ones (the first of
-- them alone unless ns.db.multiSpec), else the main spec.
local function Selected(lines)
    local ticked, out = Character().specs, {}
    for _, line in ipairs(lines) do
        if ticked[line.key] and (ns.db.multiSpec or not out[1]) then out[#out + 1] = line end
    end
    if not out[1] then out[1] = lines[1] end
    return out
end

-- The levels a twink stays at: the last of each battleground bracket (10 to
-- 19, 20 to 29...), by the client's PvpDifficulty table (build 1.60.1.71346).
Core.TWINKS = { 19, 29, 39, 49, 59 }

-- The PvP trinket a twink's set always has (Route.Set's `fixed`), by faction:
-- it has no stats, so no score would pick it. Who sells it, and the rank and
-- the honor it takes, as Forever Leveling BiS and Dungeon Journal have them:
-- the vendor data doesn't list it. The item asks for no level: from 10, the
-- first battleground bracket's. Not tested in game.
local INSIGNIA = { A = { id = 274445, npc = 12781 }, H = { id = 274444, npc = 12793 }, level = 10, rank = 2, honor = 5250 }

-- The other trinket of a twink of up to level `upTo`, also for its use (it breaks a Polymorph
-- and heals): Engineering's Minor Recombobulator. No trinket that low has stats worth
-- a slot; from 20 there are some. Not tested in game.
local RECOMBOBULATOR = { id = 4381, upTo = 19 }

-- How far a twink's set leans to Stamina (Twink.Stamina): the share of the way
-- from the weights of its level, for leveling, to a PvP build's.
Core.LEAN = { damage = 0, balanced = 0.5, stamina = 1 }

-- This character's: a key of Core.LEAN.
function Core.Lean()
    local lean = Character().lean
    return Core.LEAN[lean] and lean or "balanced"
end

function Core.SetLean(lean)
    Character().lean = lean
end

-- What the player picked for this character's set instead of a piece or an enchant of it:
-- Route.Place of the piece -> Route.Key of the other (Route.Set's `swaps`), and
-- "<group>:enchant:<spell>" -> the other's spell (Enchants.Attach's).
function Core.Swaps()
    local own = Character()
    if type(own.swaps) ~= "table" then own.swaps = {} end
    return own.swaps
end

-- Puts `to` in the set instead of what `place` names, or (nil) nothing: the set's own again.
function Core.Swap(place, to)
    Core.Swaps()[place] = to
end

-- The level this character is to stay at as a twink, or nil: a route to the
-- cap, also once it is past that level.
function Core.Twink()
    local level = ns.db and Character().twink
    return type(level) == "number" and level >= UnitLevel("player") and level or nil
end

-- Makes this character a twink of level `level` (one of Core.TWINKS), or not (nil).
function Core.SetTwink(level)
    Character().twink = level
end

-- The spec lines for the settings: each with `on` (ticked, or the main spec
-- standing in while none is).
function Core.Lines()
    if not Ready() then return {} end
    local lines = Lines()
    local on = {}
    for _, line in ipairs(Selected(lines)) do on[line.key] = true end
    for _, line in ipairs(lines) do line.on = on[line.key] or false end
    return lines
end

-- Picks spec line `key`. One spec at a time, it becomes the one. With
-- ns.db.multiSpec it is ticked or unticked among the lines that count now
-- (so the main spec standing in stays ticked); none left: the main spec again.
function Core.SelectLine(key, on)
    local ticked = {}
    if ns.db.multiSpec then
        for _, line in ipairs(Selected(Lines())) do ticked[line.key] = true end
        ticked[key] = on or nil
    elseif on then
        ticked[key] = true -- (one spec at a time: picking one drops the other)
    else
        return -- (...and the one picked can't be dropped, only swapped)
    end
    Character().specs = ticked
end

-- What line `line`'s scores depend on, as text (its stat weights, the BiS
-- settings that change scores without telling, `signature`: Scores.Signature,
-- read once per run, and whether the class is past the level its armor type
-- changes at: the BiS addon may stop counting lighter armor then), and
-- whether they also depend on worn gear (hit caps: not kept between
-- sessions).
local ARMOR_UPGRADE_LEVEL = 40 -- (the game's rule)
local function WeightsText(weights)
    local keys = {}
    for k in pairs(weights or {}) do keys[#keys + 1] = k end
    table.sort(keys)
    for i, k in ipairs(keys) do keys[i] = ("%s=%.4f"):format(k, weights[k]) end
    return table.concat(keys, ",")
end
local function LineSig(line, signature)
    local weights, info = Scores.Weights(nil, line.spec, nil, line.setup)
    return table.concat({ line.key, WeightsText(weights), Version(Scores), GameBuild(),
        UnitLevel("player") >= ARMOR_UPGRADE_LEVEL and "heavy" or "light", signature or "-" }, "|"),
        info and info.hitCaps ~= nil, info and info.toLevel
end

local stores = {}  -- line key -> { sig, items = { item ID -> false (can't wear) or { score, offScore } } }
local pending = {} -- item ID -> true: still loading
local tries = {}   -- item ID -> times it arrived and still couldn't be scored
local gaveUp = {}  -- item ID -> true: set aside this session; scored if it loads after all (ItemEvent)
local arrived = {} -- item ID -> true: was loading, and the game now has it
local asked = {}   -- item ID -> true: its data was asked for once, to tell its level, vendor's kind or binding (Build)
local statsAsked = {} -- item ID -> { [item string or link] = true }: the same, for their stats (AtTwink)

-- Whether line `n` can wear item `id` now or at a higher level: true, false,
-- or nil when the BiS addon can't tell yet. (It answers nil without
-- "loading" for gear the class or the weapon setup can't use; "loading" also
-- covers a wearable item whose gain it hasn't worked out.)
local function Usable(id, n)
    local gain, loading = Scores.Gain(id, n)
    if gain ~= nil then return true end
    local later, loadingLater = Scores.Gain(id, n, LATER)
    if later ~= nil then return true end
    if loading or loadingLater then return nil end
    return false
end

-- Line `line`'s answer for `item`: false (can't wear it, or the setup has no
-- place for it), { score, offScore }, or nil while the game is still loading it.
local function Judge(item, line)
    local id, n = item.id, line.number
    local main, off = GroupsOf(item.loc, line.setup)
    if not main then return false end
    if Usable(id, n) == false then return false end
    local score, loading = Scores.Score(id, main == "OFFHAND" and item.loc == "INVTYPE_WEAPONOFFHAND", n)
    if not score then
        if not loading then return false end
        return nil
    end
    -- (a score with the gain still unknown: the item has loaded and nothing rules it out)
    return { score = score, offScore = off and Scores.Score(id, true, n) or nil }
end

-- Asks every line of `lines` that has no answer for `item` yet.
local function ScoreOne(item, lines)
    local id, loading = item.id, false
    for _, line in ipairs(lines) do
        local answers = stores[line.key].items
        if answers[id] == nil then
            local answer = Judge(item, line)
            if answer == nil then loading = true else answers[id] = answer end
        end
    end
    pending[id] = loading or nil
    if loading and C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
end

-- Whether item `id` asks for more than `maxLevel`, the last level planned: not
-- worth scoring nor asking for its sources. QuestieDB's level counts only for
-- Classic's own items and past a margin: against the client's tables it gave
-- some of Forever's a level where the game asks for none, and 60 to a few of
-- Classic's that ask for 55. (Read first: asking the game makes it load the item.)
local FOREVER_IDS, LEVEL_MARGIN = 200000, 5
local function Beyond(id, maxLevel)
    local known = id < FOREVER_IDS and ns.Catalog.RequiredLevel(id)
    if type(known) == "number" and known > maxLevel + LEVEL_MARGIN then return true end
    local _, reqLevel = ns.Sources.Facts(id)
    return reqLevel ~= nil and reqLevel > maxLevel
end

-- Scores what has no answer yet and can be worn by `maxLevel`. (What is still
-- loading isn't asked about again here: the job's batches score it as it arrives.)
local function Score(lines, maxLevel)
    local missing, left = Missing(), {}
    for _, item in ipairs(items) do
        local id = item.id
        if not pending[id] and not gaveUp[id] and not missing[id] then
            local asked = false
            for _, line in ipairs(lines) do
                asked = asked or stores[line.key].items[id] == nil
            end
            if asked then
                if not Beyond(id, maxLevel) then left[#left + 1] = item end
                Breathe()
            end
        end
    end
    -- (counted of those alone: of every item, it read as if it scored them all)
    for i, item in ipairs(left) do
        ScoreOne(item, lines)
        Progress("Scoring items", L["Scoring items %d/%d"], i, #left)
        Breathe()
    end
end

-- Whether saved answers `saved` (item ID -> answer) of line `line` still
-- hold: a sample of them, spread over the whole set, against fresh ones.
-- Also returns how many of the sample could be compared (the rest: loading).
local function Canary(saved, line)
    local ids, compared = {}, 0
    for id in pairs(saved) do ids[#ids + 1] = id end
    table.sort(ids)
    for i = 1, #ids, math.max(1, math.floor(#ids / CANARY)) do
        local item = itemById[ids[i]]
        local fresh = item and Judge(item, line)
        local old = saved[ids[i]]
        if fresh == nil then
            if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(ids[i]) end
        else
            compared = compared + 1
            if (fresh == false) ~= (old == false) then return false, compared end
            if fresh and (math.abs(fresh.score - (old.score or 0)) > 0.01
                or math.abs((fresh.offScore or 0) - (old.offScore or 0)) > 0.01) then return false, compared end
        end
        Breathe()
    end
    return true, compared
end

-- Makes sure line `line` has a store for its scores as they stand now: the
-- one in use, else the saved one if it passes the check, else an empty one
-- (`signature`: LineSig's). Returns what happened to the cache, and the level
-- its weights run to.
local function Open(line, signature)
    local sig, volatile, toLevel = LineSig(line, signature)
    local store = stores[line.key]
    if store and store.sig == sig then return "in use", toLevel end
    local name, scores = UnitName("player"), Cache().scores
    -- (an older version's saved scores: another shape)
    if type(scores[name]) ~= "table" or scores[name].key then scores[name] = {} end
    local saved, how = scores[name][line.key], "none"
    if volatile then
        store, scores[name][line.key], how = { sig = sig, items = {} }, nil, "not kept"
    elseif type(saved) == "table" and saved.sig == sig and type(saved.items) == "table" then
        -- (right after login the sample may still be loading: a few tries
        -- before the saved scores are used unchecked)
        local ok, compared
        for _ = 1, 4 do
            ok, compared = Canary(saved.items, line)
            if not ok or compared > 0 or not next(saved.items) then break end
            Wait(1)
        end
        if ok then
            store, how = saved, ("used, %d checked"):format(compared)
        else
            how = "failed the check"
            store = { sig = sig, items = {} }
            scores[name][line.key] = store
        end
    else
        how = saved and (saved.sig == sig and "failed the check" or "other weights") or "none"
        store = { sig = sig, items = {} }
        scores[name][line.key] = store
    end
    stores[line.key] = store
    return how, toLevel
end

---------------------------------------------------------------- 3. route

local function Player()
    local _, _, raceId = UnitRace("player")
    local _, _, classId = UnitClass("player")
    return {
        faction = UnitFactionGroup("player") == "Horde" and "H" or "A",
        raceMask = ns.QuestSource.RaceMask(raceId) or 2 ^ (raceId - 1),
        classMask = 2 ^ (classId - 1),
        level = UnitLevel("player"),
    }
end

-- The level item `id` asks for: the game's (0: none), else QuestieDB's; nil
-- while unknown. (QuestieDB's 0 isn't taken for none: read as 0, items the
-- game says ask for 39 to 45 came out as wearable now, seen in a player's
-- dump; whether QuestieDB gave 0 or nothing for them isn't known.) QuestieDB's
-- may be wrong: asking the game (Facts) makes it load the item, and ItemEvent
-- has the route worked out again if it then says another, and keeps that one (Levels).
local guessed = {} -- item ID -> the level taken while the game hadn't told its own: the kept one, else QuestieDB's
local function ReqLevel(id)
    local _, reqLevel = ns.Sources.Facts(id)
    if reqLevel then return reqLevel end
    local known = Levels()[id]
    if not known then
        known = ns.Catalog.RequiredLevel(id)
        if type(known) ~= "number" or known <= 0 then return nil end
    end
    guessed[id] = known
    return known
end

-- The level from which the class wears body armor of type `armor` (1 cloth to
-- 4 plate; nil: no body armor): its heaviest type only opens at
-- ARMOR_UPGRADE_LEVEL, whatever lower level an item of it asks for.
local LATE_ARMOR = { WARRIOR = 4, PALADIN = 4, HUNTER = 3, SHAMAN = 3 }
local function ArmorLevel(armor)
    local _, class = UnitClass("player")
    return armor and armor == LATE_ARMOR[class] and ARMOR_UPGRADE_LEVEL or 0
end

-- The weapon types (item subclass) line `line`'s character can't wield yet,
-- each with the level a weapon master teaches it at (the levels Forever
-- Leveling BiS goes by, which its API doesn't give): wielded now when it
-- gives one of a few low items of the type a gain. Empty from the last of
-- those levels on. Not tested in game.
local TRAIN_LEVEL, TRAIN_LATER = 10, { [6] = 20 } -- (6: polearms)
local LAST_TRAIN = 20
local function WeaponLevels(level, line, maxLevel)
    local out = {}
    if level >= LAST_TRAIN then return out end
    local answers, wielded, asks = stores[line.key].items, {}, {}
    for _, item in ipairs(items) do
        local _, _, _, _, _, classId, subclassId = Instant(item.id)
        local answer = answers[item.id]
        -- (one left unscored for its level tells of its type too)
        if classId == 2 and not wielded[subclassId] and (answer or answer == nil and Beyond(item.id, maxLevel)) then
            out[subclassId] = TRAIN_LATER[subclassId] or TRAIN_LEVEL
            local req = (asks[subclassId] or 0) < 5 and ReqLevel(item.id)
            if req and req <= level then
                local gain, loading = Scores.Gain(item.id, line.number)
                if gain ~= nil then
                    wielded[subclassId], out[subclassId] = true, nil
                elseif not loading then
                    asks[subclassId] = (asks[subclassId] or 0) + 1
                end
            end
        end
        Breathe()
    end
    return out
end

-- The level from which lighter body armor stops being planned, and the armor
-- type (1 cloth to 4 plate) that counts from then on: when the class comes to
-- wear a heavier type than it can now (mail to plate, leather to mail), at
-- ARMOR_UPGRADE_LEVEL. Nil when its armor doesn't change by `maxLevel`. `line`:
-- the spec line whose answers say what it can ever wear; what it can wear
-- now is asked of a few low items of each type.
local function ArmorUpgrade(level, line, maxLevel)
    if level >= ARMOR_UPGRADE_LEVEL or maxLevel < ARMOR_UPGRADE_LEVEL then return nil end
    local answers = stores[line.key].items
    local finalMax, low = 0, {}
    for _, item in ipairs(items) do
        if item.armor and answers[item.id] then
            finalMax = math.max(finalMax, item.armor)
            local req = ReqLevel(item.id)
            if req and req <= level then
                low[item.armor] = low[item.armor] or {}
                if #low[item.armor] < 5 then table.insert(low[item.armor], item.id) end
            end
        end
        Breathe()
    end
    local nowMax = 0
    for armor = finalMax, 1, -1 do
        for _, id in ipairs(low[armor] or {}) do
            if Scores.Gain(id, line.number) ~= nil then nowMax = armor break end
        end
        if nowMax > 0 then break end
    end
    if nowMax == 0 or finalMax <= nowMax then return nil end
    return ARMOR_UPGRADE_LEVEL, finalMax
end

local wornGivenUp = {} -- item link -> true: worn, and the BiS addon never got to score it
local WEAPON_GROUP = { MAINHAND = true, OFFHAND = true, RANGED = true }
local JEWELRY_GROUP = { NECK = true, FINGER = true, TRINKET = true }

-- A relic whose effect no stat tells still beats an empty slot, and no other one.
local RELIC = 0.01

local shifts = {} -- line key -> what its scores change by at the twink's level (Twink.Shift; nil: nothing), as Gather last set it

-- Line `line`'s score `score` for item `id` (`item`: its item string or link;
-- `offHand`: as an off-hand weapon) at the twink's level. While the game is
-- still loading its stats, the score of now: the job's batches build the set
-- again when they arrive.
local function AtTwink(line, id, item, score, offHand)
    local shift = shifts[line.key]
    if not (score and shift) then return score end
    local more = shift(item, offHand)
    if more then
        score = math.max(0, score + more)
        return score == 0 and select(4, Instant(id)) == "INVTYPE_RELIC" and RELIC or score
    end
    local waiting = statsAsked[id] or {}
    if not waiting[item] and not Missing()[id] then
        waiting[item] = true
        statsAsked[id], pending[id] = waiting, true
        itemById[id] = itemById[id] or { id = id, loc = select(4, Instant(id)) }
        if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
    end
    return score
end

-- An item with a random suffix (a source of Sources.Of with `suffix`) is
-- scored by its link, per spec line; kept for the session only, apart from
-- the item's own score (the saved one: a dungeon drops it with any suffix).
-- (`scores`: at the character's level, as BiS gives them)
local variantScores = {} -- line key -> { sig, scores = { "<id>:<suffix>:<off>" -> score } }

-- Line `line`'s score for `item` with random suffix `suffix` (as an off-hand
-- weapon with `offHand`); nil and true while the game is still loading it.
local function VariantScore(item, suffix, line, offHand)
    local sig = stores[line.key].sig
    local kept = variantScores[line.key]
    if not kept or kept.sig ~= sig then
        kept = { sig = sig, scores = {} }
        variantScores[line.key] = kept
    end
    local key = ("%d:%d:%s"):format(item.id, suffix, tostring(offHand or false))
    local itemString = ns.Sources.ItemString(item.id, suffix)
    if kept.scores[key] then return AtTwink(line, item.id, itemString, kept.scores[key], offHand) end
    -- (the BiS addon tells a suffixed item by its link's name; the suffix's
    -- stats come from the game, or from its own data until the game has them)
    local name, link = VariantInfo(itemString)
    link = link or ("|H%s|h[%s]|h"):format(itemString, name or "?")
    local score, loading = Scores.Score(link, offHand, line.number)
    if score then kept.scores[key] = score end
    return AtTwink(line, item.id, itemString, score, offHand), loading
end

-- The bonus IDs of item link `link` (a random suffix is one): an item
-- string's 13th field is how many follow it.
local function Bonuses(link)
    local out, fields = {}, {}
    for f in ((link and link:match("item:([%-%d:]*)") or "") .. ":"):gmatch("([^:]*):") do fields[#fields + 1] = tonumber(f) or false end
    for i = 14, 13 + (fields[13] or 0) do out[#out + 1] = fields[i] or nil end
    return out
end

-- The enchant ID on item link `link`, nil for none.
local function Effect(link)
    return tonumber((link or ""):match("item:%d+:(%d+)"))
end

-- Gear the character already has and doesn't wear, under the settings:
-- { { link, where = "bags"|"bank" } }. The bank's is what SaveBank kept.
local function Owned()
    local out = {}
    if not ns.db.owned then return out end
    if ns.db.ownedBags then
        for _, link in ipairs(ns.Sources.BagLinks()) do out[#out + 1] = { link = link, where = "bags" } end
    end
    if ns.db.ownedBank then
        for _, link in ipairs(Character().bank) do out[#out + 1] = { link = link, where = "bank" } end
    end
    return out
end

-- Keeps the gear in the bank (the game only tells while it is open).
local function SaveBank()
    local kept = {}
    for _, link in ipairs(ns.Sources.BankLinks()) do
        local _, _, _, loc = Instant(link)
        if loc and (ARMOR[loc] or HANDS[loc]) then kept[#kept + 1] = link end
    end
    Character().bank = kept
end

-- What Route.Build plans from for spec line `line`: its slot groups, each
-- with what is worn, its candidates and (with auctionMissed) those over a
-- price cap (`dear`), by the line's own scores and weapon setup. With
-- `offers`, each group also has what is for sale for it and can be worn now
-- (Route.Offers' `offers`).
local function Gather(line, level, maxLevel, offers)
    local player, db = Player(), Settings()
    -- (a twink is taken where it couldn't go by itself: a quest counts from the level it asks for, a
    -- boss's loot from the level its dungeon lets in at; and it has the time to learn a profession, or to
    -- wait for what the auction house had)
    local twink = Core.Twink()
    if twink then
        db.questBelow, db.dungeonBelow, db.dungeonEntry = 99, 99, true
        db.skillCap, db.anySighting = ns.Twink.SkillCap(twink), true
    end
    shifts[line.key] = twink and ns.Twink.Shift(line, twink) or nil
    local setup = line.setup
    local wantDear = db.auction and db.auctionMissed
    -- (worn gear still loading right after login would score as empty slots:
    -- waited for once; what still hasn't loaded then isn't waited for again)
    for try = 1, 10 do
        local loading = false
        for slot = 1, 18 do
            local link = GetInventoryItemLink("player", slot)
            if link and not wornGivenUp[link] and not Scores.Score(link) and select(2, Scores.Score(link)) then
                loading = true
                if try == 10 then wornGivenUp[link] = true end
            end
        end
        if not loading then break end
        Wait(0.5)
    end
    local byKey, groups = {}, {}
    for _, g in ipairs(Core.GROUPS) do
        if not db.slotsOff[g.key] then
            local group = { key = g.key, candidates = {}, dear = {}, offers = {}, worn = {},
                tolerance = (WEAPON_GROUP[g.key] and db.weaponTolerance
                    or JEWELRY_GROUP[g.key] and db.jewelryTolerance or db.tolerance) / 100 }
            for i, slot in ipairs(g.slots) do
                local link, id = GetInventoryItemLink("player", slot), GetInventoryItemID("player", slot)
                local offHand = slot == 17 and setup == "dualwield"
                group.worn[i] = { id = id, suffixes = Bonuses(link), effect = Effect(link),
                    score = link and AtTwink(line, id, link, Scores.Score(link, offHand, line.number), offHand) or 0,
                    twoHand = link and select(4, Instant(link)) == "INVTYPE_2HWEAPON" or nil }
            end
            byKey[g.key] = group
            groups[#groups + 1] = group
        end
    end
    -- (the hands are judged together: Route.Build)
    if byKey.MAINHAND and byKey.OFFHAND then byKey.MAINHAND.pair, byKey.OFFHAND.pair = "OFFHAND", "MAINHAND" end
    local veto, missing = Character().veto, Missing()
    local heavyFrom, heavy
    if db.classArmor then heavyFrom, heavy = ArmorUpgrade(level, line, maxLevel) end
    Core.heavyFrom = heavyFrom
    Core.untold = 0 -- (the dump's: items left out until the game tells their level or binding; 0 in a complete route)
    local weaponLevels = WeaponLevels(level, line, maxLevel)
    -- The level from which the character can wear item `id` (`armor`: its
    -- body armor type), the level it asks for (`reqLevel`) included.
    local function WearLevel(id, reqLevel, armor)
        local _, _, _, _, _, classId, subclassId = Instant(id)
        return math.max(reqLevel, ArmorLevel(armor), classId == 2 and weaponLevels[subclassId] or 0)
    end
    -- What the character has already (bags, bank): each copy a candidate of its
    -- own, scored by its link (its random suffix counts), from where it is.
    -- It stands in for the same item from any other source.
    local insignia, heldAt = INSIGNIA[player.faction], {} -- (heldAt: item ID -> "bags" or "bank")
    local have = {} -- candidate key (Route's: item ID, or "<id>:<suffix>") -> true
    Core.owned = { bags = 0, bank = 0, planned = 0 } -- (the dump's)
    for _, o in ipairs(Owned()) do
        local id, _, _, loc, _, classId, subclassId = Instant(o.link)
        local main, off = GroupsOf(loc, setup)
        local suffix = Bonuses(o.link)[1]
        local key = suffix and (id .. ":" .. suffix) or id
        heldAt[id] = heldAt[id] or o.where
        if main then Core.owned[o.where] = Core.owned[o.where] + 1 end
        if main and not have[key] and not veto[id] and not veto[key] and Usable(id, line.number) ~= false then
            local armor = classId == 4 and loc ~= "INVTYPE_CLOAK" and subclassId >= 1 and subclassId <= 4 and subclassId or nil
            local level = ReqLevel(id)
            for _, place in ipairs({ { main, main == "OFFHAND" and loc == "INVTYPE_WEAPONOFFHAND" }, { off, true } }) do
                local group = place[1] and byKey[place[1]]
                local score, loading = group and Scores.Score(o.link, place[2], line.number)
                if score and level then
                    score = AtTwink(line, id, o.link, score, place[2])
                    have[key] = true
                    Core.owned.planned = Core.owned.planned + 1
                    table.insert(group.candidates, { id = id, suffix = suffix, score = score,
                        twoHand = loc == "INVTYPE_2HWEAPON" or nil,
                        lastLevel = heavyFrom and armor and armor < heavy and heavyFrom - 1 or nil,
                        sources = { { type = "owned", where = o.where, level = WearLevel(id, level, armor),
                            owned = true, effect = Effect(o.link) } } })
                elseif (loading or score) and not asked[id] and not missing[id] then
                    -- (a bank item from an earlier session, its score or its
                    -- level unknown: the job's batches build the route again
                    -- when it arrives. Not tested in game for its level)
                    asked[id], pending[id] = true, true
                    itemById[id] = itemById[id] or { id = id, loc = loc, armor = armor }
                    if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
                end
            end
        end
    end
    if twink and byKey.TRINKET and not veto[insignia.id] then
        local id, npc, quality = insignia.id, insignia.npc, ns.Sources.Facts(insignia.id)
        if (quality or 0) <= db.maxQuality then
            local zone = ns.VendorSource.Zone(npc)
            byKey.TRINKET.fixed = { { id = id, source = heldAt[id]
                and { type = "owned", where = heldAt[id], level = level, owned = true }
                or { type = "vendor", kind = "pvp", level = INSIGNIA.level, rank = INSIGNIA.rank, honor = INSIGNIA.honor,
                    name = ns.VendorSource.Name(npc),
                    zone = zone and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(zone) or nil } } }
        end
        -- (no source lists it, so nothing else asks the game for it: its name and colour)
        if not quality and not asked[id] and not missing[id] then
            asked[id], pending[id] = true, true
            itemById[id] = itemById[id] or { id = id, loc = "INVTYPE_TRINKET" }
            if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
        end
    end
    if twink and twink <= RECOMBOBULATOR.upTo and byKey.TRINKET and not veto[RECOMBOBULATOR.id] then
        local id, best = RECOMBOBULATOR.id, nil
        local need = ns.SkillData[id]
        if heldAt[id] then
            best = { type = "owned", where = heldAt[id], level = level, owned = true }
        elseif need and need[2] <= db.skillCap and (ns.Sources.Facts(id) or 0) <= db.maxQuality then
            -- (its cheapest source, a price not known last)
            for _, src in ipairs((ns.Sources.Of(id, 0, player, db))) do
                if not best or (src.price or math.huge) < (best.price or math.huge) then best = src end
            end
        end
        if best then
            if need and not ns.Sources.HasSkill(ns.db, need[1], need[2]) then best.needs = need end
            byKey.TRINKET.fixed = byKey.TRINKET.fixed or {}
            table.insert(byKey.TRINKET.fixed, { id = id, source = best })
        end
    end
    -- Adds what is for sale of `item`, each random suffix apart, to the
    -- groups of `entry` and `offEntry` (its candidates, in groups `main` and `off`).
    local function Offer(item, entry, main, offEntry, off)
        for _, o in ipairs(ns.Sources.Offers(item.id, db)) do
            for _, place in ipairs({ { entry, main, main == "OFFHAND" and item.loc == "INVTYPE_WEAPONOFFHAND" },
                { offEntry, off, true } }) do
                local own = place[1]
                if own and not veto[item.id .. ":" .. tostring(o.suffix)] then
                    local score, wait = own.score, nil
                    if o.suffix then score, wait = VariantScore(item, o.suffix, line, place[3]) end
                    if score then
                        table.insert(byKey[place[2]].offers, { id = item.id, suffix = o.suffix, score = score,
                            twoHand = own.twoHand, price = o.price, age = o.age })
                    elseif wait and not asked[item.id] and not missing[item.id] then
                        asked[item.id], pending[item.id] = true, true
                        if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(item.id) end
                    end
                end
            end
        end
    end
    local answers = stores[line.key].items
    -- What item `item` scores for a twink that could wear it but for a
    -- profession it can still learn (SkillData.lua), as an answer of Judge's;
    -- the BiS addon says it can't wear it, without saying why: it could if
    -- it wears others of its kind.
    local kinds -- "<class>:<subclass>", and a weapon's slot, of what it can wear -> true
    local function Kind(id)
        local _, _, _, loc, _, classId, subclassId = Instant(id)
        return ("%s:%s:%s"):format(tostring(classId), tostring(subclassId), classId == 2 and loc or "")
    end
    local function WithSkill(item)
        local need = db.skillCap and ns.SkillData[item.id]
        local main, off = GroupsOf(item.loc, setup)
        if not (need and main and need[2] <= db.skillCap) then return nil end
        if not kinds then
            kinds = {}
            for _, other in ipairs(items) do
                if answers[other.id] then kinds[Kind(other.id)] = true end
                Breathe()
            end
        end
        if not kinds[Kind(item.id)] then return nil end
        local score, loading = Scores.Score(item.id, main == "OFFHAND" and item.loc == "INVTYPE_WEAPONOFFHAND", line.number)
        if score then return { score = score, offScore = off and Scores.Score(item.id, true, line.number) or nil } end
        if loading and not asked[item.id] and not missing[item.id] then
            asked[item.id], pending[item.id] = true, true
            if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(item.id) end
        end
    end
    for _, item in ipairs(items) do
        local own, needs = answers[item.id], nil
        if own == false then
            own = WithSkill(item)
            needs = own and ns.SkillData[item.id]
        end
        -- (one scored for a longer plan is left out here)
        own = own and not Beyond(item.id, maxLevel) and own
        local main, off = GroupsOf(item.loc, setup)
        local twoHand = item.loc == "INVTYPE_2HWEAPON" or nil
        local entry = own and main and byKey[main] and { id = item.id, score = own.score, twoHand = twoHand }
        local offEntry = own and off and own.offScore and byKey[off] and { id = item.id, score = own.offScore }
        -- (a quality the game hasn't told yet passes)
        if (entry or offEntry) and not veto[item.id] and (ns.Sources.Facts(item.id) or 0) <= db.maxQuality then
            local reqLevel = ReqLevel(item.id)
            -- (a level not known isn't taken for 0, which would make the item
            -- one to have now: left out until the game has it. Not tested in game)
            local sources, loading, cut = {}, true, nil
            if reqLevel then
                local wearLevel = WearLevel(item.id, reqLevel, item.armor)
                if twink and wearLevel <= twink then
                    local plainString = ("item:%d"):format(item.id)
                    if entry then
                        entry.score = AtTwink(line, item.id, plainString, own.score, main == "OFFHAND" and item.loc == "INVTYPE_WEAPONOFFHAND")
                    end
                    if offEntry then offEntry.score = AtTwink(line, item.id, plainString, own.offScore, true) end
                end
                if offers and wearLevel <= level then Offer(item, entry, main, offEntry, off) end
                sources, loading, cut = ns.Sources.Of(item.id, reqLevel, player, db,
                    wantDear and wearLevel <= level + ns.Route.SOON)
                -- (raised here: the cap per level in Sources.Of goes by the item's own level)
                for _, list in ipairs({ sources, cut or {} }) do
                    for _, src in ipairs(list) do
                        src.level, src.needs = math.max(src.level, wearLevel), needs or src.needs
                    end
                end
            end
            -- (its level, its vendor's kind, or whether a craft binds when picked
            -- up, isn't known until the game has the item: the job's batches build
            -- the route again when it arrives; asked once)
            if loading and not missing[item.id] then Core.untold = Core.untold + 1 end
            if loading and not asked[item.id] and not missing[item.id] then
                asked[item.id], pending[item.id] = true, true
                if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(item.id) end
            end
            -- (seen at the auction house with random suffixes: each is another
            -- item for its score. The best of them for this line is a candidate
            -- of its own, from that source alone; the rest stay with the item.
            -- With `cut`, those over a price cap too: each a dear candidate of its
            -- own, so that a dearer one doesn't hide one just over the cap)
            local plain, dearPlain, best, bestOff = {}, {}, {}, {}
            local function Consider(src, n)
                if not src.suffix then
                    if n == 1 then plain[#plain + 1] = src else dearPlain[#dearPlain + 1] = src end
                elseif not veto[item.id .. ":" .. src.suffix] and not have[item.id .. ":" .. src.suffix] then
                    local score, wait = entry and VariantScore(item, src.suffix, line, main == "OFFHAND" and item.loc == "INVTYPE_WEAPONOFFHAND")
                    local offScore, offWait = offEntry and VariantScore(item, src.suffix, line, true)
                    if (wait or offWait) and not asked[item.id] and not missing[item.id] then
                        asked[item.id], pending[item.id] = true, true
                        if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(item.id) end
                    end
                    if n == 2 then
                        if score then
                            table.insert(byKey[main].dear, { id = item.id, suffix = src.suffix, score = score,
                                twoHand = twoHand, sources = { src } })
                        end
                        if offScore then
                            table.insert(byKey[off].dear, { id = item.id, suffix = src.suffix, score = offScore, sources = { src } })
                        end
                        return
                    end
                    local b = best[1]
                    if score and (not b or score > b.score or (score == b.score and src.price < b.sources[1].price)) then
                        best[1] = { id = item.id, suffix = src.suffix, score = score, twoHand = twoHand, sources = { src } }
                    end
                    b = bestOff[1]
                    if offScore and (not b or offScore > b.score or (offScore == b.score and src.price < b.sources[1].price)) then
                        -- (its own copy of the source: Route.Build sorts a candidate's sources)
                        local copy = {}
                        for k, v in pairs(src) do copy[k] = v end
                        bestOff[1] = { id = item.id, suffix = src.suffix, score = offScore, sources = { copy } }
                    end
                end
            end
            for _, src in ipairs(sources) do Consider(src, 1) end
            for _, src in ipairs(cut or {}) do Consider(src, 2) end
            sources = plain
            if best[1] then table.insert(byKey[main].candidates, best[1]) end
            if bestOff[1] then table.insert(byKey[off].candidates, bestOff[1]) end
            -- (lighter armor isn't picked once the heavier type is open)
            local lastLevel = heavyFrom and item.armor and item.armor < heavy and heavyFrom - 1 or nil
            if sources[1] and not have[item.id] then
                if entry then
                    entry.lastLevel = lastLevel
                    entry.sources = sources
                    table.insert(byKey[main].candidates, entry)
                end
                if offEntry then
                    -- (its own copy: Route.Build sorts a candidate's sources)
                    local copy = {}
                    for i, src in ipairs(sources) do copy[i] = src end
                    offEntry.sources = copy
                    table.insert(byKey[off].candidates, offEntry)
                end
            end
            -- (the plain item over a price cap: its other sources and the dear one)
            if dearPlain[1] and not have[item.id] then
                for _, place in ipairs({ { entry, main }, { offEntry, off } }) do
                    if place[1] then
                        local all = {}
                        for _, src in ipairs(sources) do all[#all + 1] = src end
                        for _, src in ipairs(dearPlain) do all[#all + 1] = src end
                        table.insert(byKey[place[2]].dear, { id = item.id, score = place[1].score, twoHand = place[1].twoHand,
                            lastLevel = lastLevel, sources = all })
                    end
                end
            end
        end
        Breathe()
    end
    groups.sets = twink and ns.Twink.Sets(line, twink) or nil
    return groups
end

-- The route through slot groups `groups` (Gather's). `quests`: the quests
-- routes before it already planned (Route.Build). Returns its steps, what
-- the price caps leave out (with auctionMissed) and what the levels rule
-- skips now (Route.Build's). For a twink, its final set at `maxLevel` alone.
local function RouteOf(groups, level, maxLevel, quests)
    local db = ns.db
    -- (the price caps are the Auction chip's options: off, nothing is capped)
    local perPoint = db.auction and db.auctionPerPoint * 10000 or 0
    if Core.Twink() then return ns.Route.Set(groups, level, maxLevel, quests, perPoint, Core.Swaps()), nil, {} end
    local perUse = db.auction and db.auctionPerUse * 10000 or 0
    local steps, skipped = ns.Route.Build(groups, level, maxLevel, db.minGain, db.minLast, quests, perPoint, perUse)
    local missed
    if db.auction and db.auctionMissed then
        missed = ns.Route.Missed(groups, steps, level, maxLevel, db.minGain, perPoint, db.minLast, perUse)
        for _, m in ipairs(ns.Route.MissedAhead(groups, steps, level, maxLevel, db.minGain, perPoint, db.minLast, perUse)) do
            missed[#missed + 1] = m
        end
    end
    return steps, missed, skipped
end

-- The route for spec line `line`: its own scores, its own weapon setup.
local function Build(line, level, maxLevel, quests)
    return RouteOf(Gather(line, level, maxLevel), level, maxLevel, quests)
end

-- What the auction house has now for spec line `line` (Route.Offers).
local function Offers(line, level, maxLevel)
    local db = ns.db
    return ns.Route.Offers(Gather(line, level, maxLevel, true), level, maxLevel, db.minGain, db.minLast,
        db.auction and db.auctionPerPoint * 10000 or 0, db.auction and db.auctionPerUse * 10000 or 0)
end

-- The routes of several spec lines as one list: `routes[n]` is the steps of
-- `lines[n]`. An item two lines both plan for the same slot is one step,
-- at the lowest of their levels; every step says which lines it is for:
--   step.specs = { { label, level, score, prevId, prevScore, untilLevel, gain, base,
--     betterLevel (a skipped one's: Route.Build) } }
-- (the step's own level, score... are its first line's).
local function Merge(routes, lines)
    local out, byItem = {}, {}
    for n, steps in ipairs(routes) do
        for _, s in ipairs(steps) do
            local key = s.group .. ":" .. s.id .. ":" .. (s.suffix or 0) -- (another suffix: another item)
            local own = { label = lines[n].label, level = s.level, score = s.score, prevId = s.prevId,
                prevScore = s.prevScore, untilLevel = s.untilLevel, gain = s.gain, base = s.base,
                betterLevel = s.betterLevel }
            local step = byItem[key]
            if step then
                step.level = math.min(step.level, s.level)
                table.insert(step.specs, own)
            else
                s.specs = { own }
                byItem[key] = s
                out[#out + 1] = s
            end
        end
    end
    for i, s in ipairs(out) do
        s.order = i
        s.all = #s.specs == #lines -- (every line plans it)
    end
    table.sort(out, function(x, y)
        if x.level ~= y.level then return x.level < y.level end
        return x.order < y.order
    end)
    return out
end

-- Steps `a` and `b` as one list in level order (at the same level, `a`'s first).
local function Join(a, b)
    local out = {}
    for _, s in ipairs(a) do out[#out + 1] = s end
    for _, s in ipairs(b) do out[#out + 1] = s end
    for i, s in ipairs(out) do s.order = i end
    table.sort(out, function(x, y)
        if x.level ~= y.level then return x.level < y.level end
        return x.order < y.order
    end)
    return out
end

-- One route for several spec lines at once (ns.db.specMix "average"). An armor
-- or jewelry item scores the mean of the lines' scores, each line's put in
-- the first line's points first, scaled by its best candidates of each slot
-- (not by what is worn: that is one spec's gear, and the others would score
-- it low and count too much), so that a line with bigger numbers doesn't
-- decide alone; an item a line can't wear counts 0 for it. The scores of the steps
-- are in the first line's points. The weapons stay each
-- line's own route, as with several routes: their setups differ (a
-- two-hander, a shield, dual wield). Returns as Build does; the weapons'
-- steps carry `specs` (Merge's), the averaged ones don't.
local function Average(lines, level, maxLevel, quests)
    local per = {}
    for n, line in ipairs(lines) do per[n] = Gather(line, level, maxLevel) end
    -- (a line's points: its best candidate of each slot open by `maxLevel`, together)
    local function Points(groups)
        local total = 0
        for _, g in ipairs(groups) do
            if not WEAPON_GROUP[g.key] then
                local top = 0
                for _, c in ipairs(g.candidates) do
                    local open = false
                    for _, src in ipairs(c.sources) do open = open or src.level <= maxLevel end
                    if open then top = math.max(top, c.score) end
                end
                total = total + top * #g.worn
            end
        end
        return total
    end
    local points = {}
    for n, groups in ipairs(per) do points[n] = Points(groups) end
    local scale = {}
    for n in ipairs(per) do scale[n] = points[1] > 0 and points[n] > 0 and points[1] / points[n] or 1 end
    -- (`lists[n]`: line n's candidates of one group, as one list of candidates)
    local function Blend(lists)
        local out, byKey = {}, {}
        for n, list in ipairs(lists) do
            for _, c in ipairs(list) do
                local key = c.suffix and (c.id .. ":" .. c.suffix) or c.id
                local b = byKey[key]
                if not b then
                    b = { id = c.id, suffix = c.suffix, twoHand = c.twoHand, lastLevel = c.lastLevel,
                        sources = c.sources, scores = {}, own = {} }
                    byKey[key] = b
                    out[#out + 1] = b
                end
                b.scores[n] = math.max(b.scores[n] or 0, c.score * scale[n])
                b.own[n] = b.scores[n] / scale[n]
            end
        end
        for _, b in ipairs(out) do
            Breathe()
            local sum = 0
            for n, line in ipairs(lines) do
                -- (a line lists only its own best random suffix of an item: another
                -- line's best, which it can wear, is scored for it here; still
                -- loading, it counts 0 until the game has it)
                if not b.scores[n] and b.suffix and stores[line.key].items[b.id] then
                    b.own[n] = VariantScore(b, b.suffix, line) or 0
                    b.scores[n] = b.own[n] * scale[n]
                end
                b.own[n] = b.own[n] or 0
                sum = sum + (b.scores[n] or 0)
            end
            b.score, b.scores = sum / #lines, nil
        end
        return out
    end
    -- (every line has the same groups, in the same order: the slots' settings are one)
    local groups, weapons = {}, {}
    for i, g in ipairs(per[1]) do
        if WEAPON_GROUP[g.key] then
            for n, own in ipairs(per) do
                weapons[n] = weapons[n] or {}
                table.insert(weapons[n], own[i])
            end
        else
            local worn, cands, dear = {}, {}, {}
            for k, w in ipairs(g.worn) do
                local sum = 0
                for n, own in ipairs(per) do sum = sum + own[i].worn[k].score * scale[n] end
                local own = {}
                for n, line in ipairs(per) do own[n] = line[i].worn[k].score end
                worn[k] = { id = w.id, suffixes = w.suffixes, twoHand = w.twoHand, score = sum / #lines, own = own }
            end
            for n, own in ipairs(per) do cands[n], dear[n] = own[i].candidates, own[i].dear end
            groups[#groups + 1] = { key = g.key, tolerance = g.tolerance, worn = worn, fixed = g.fixed,
                candidates = Blend(cands), dear = Blend(dear) }
        end
    end
    -- (the bonuses of item sets, by their mean too; a set with a weapon counts here without it)
    if per[1].sets then
        local byId = {}
        groups.sets = {}
        for n, own in ipairs(per) do
            for _, set in ipairs(own.sets) do
                local b = byId[set.id]
                if not b then
                    b = { id = set.id, items = set.items, bonuses = {} }
                    byId[set.id], groups.sets[#groups.sets + 1] = b, b
                end
                for _, bonus in ipairs(set.bonuses) do
                    b.bonuses[#b.bonuses + 1] = { pieces = bonus.pieces, score = bonus.score * scale[n] / #lines }
                end
            end
        end
    end
    local steps, missed, skipped = RouteOf(groups, level, maxLevel, quests)
    -- (what each step brings each line, in its own points, over what the slot
    -- holds then: step.perSpec = { { label, gain, base } })
    local held, byKey = {}, {}
    for _, g in ipairs(groups) do
        held[g.key] = {}
        for k, w in ipairs(g.worn) do held[g.key][k] = w.own end
        for _, c in ipairs(g.candidates) do byKey[g.key .. ":" .. (c.suffix and (c.id .. ":" .. c.suffix) or c.id)] = c.own end
    end
    for _, s in ipairs(steps) do
        local own = byKey[s.group .. ":" .. (s.suffix and (s.id .. ":" .. s.suffix) or s.id)]
        local before = held[s.group][s.slot]
        if own and before and not s.fixed then
            s.perSpec = {}
            for n, line in ipairs(lines) do
                s.perSpec[n] = { label = line.label, gain = own[n] - before[n], base = before[n] }
            end
            held[s.group][s.slot] = own
        end
    end
    local routes, missedOwn, skippedOwn = {}, {}, {}
    for n in ipairs(lines) do
        routes[n], missedOwn[n], skippedOwn[n] = RouteOf(weapons[n] or {}, level, maxLevel, quests)
    end
    return Join(steps, Merge(routes, lines)), missed and Join(missed, Merge(missedOwn, lines)),
        Join(skipped, Merge(skippedOwn, lines))
end

---------------------------------------------------------------- driving it

Core.status = "idle" -- "idle", "working", "done", "missing" or "error"

local function Count(t)
    local n = 0
    for _ in pairs(t or {}) do n = n + 1 end
    return n
end

-- What a rerun would change the route for: worn gear, level, the spec lines,
-- their weights, the BiS settings that change scores and the gear owned.
-- Only owned gear counts (Gather skips the rest), so looting anything else
-- doesn't rerun. Kept in bag order: Gather keeps the first copy of an item.
local function InputSig()
    local parts, signature, twink = { UnitLevel("player") }, Scores.Signature(), Core.Twink()
    for _, line in ipairs(Selected(Lines())) do
        parts[#parts + 1] = (LineSig(line, signature))
        if twink then parts[#parts + 1] = WeightsText(ns.Twink.Weights(line, twink)) end
    end
    for slot = 1, 18 do parts[#parts + 1] = GetInventoryItemLink("player", slot) or "" end
    for _, o in ipairs(Owned()) do
        local _, _, _, loc = Instant(o.link)
        if loc and (ARMOR[loc] or HANDS[loc]) then parts[#parts + 1] = o.link end
    end
    return table.concat(parts, "|")
end
InputSig = Measure.Timed("InputSig", InputSig)

local lastSig
local lastLines = {} -- the lines of the last run (the dump's)

-- Also checked on opening the window, as nothing tells when they change
-- while it is closed: the day (the auction caps count an item's age in days)
-- and this character's profession skills (the recipes it can learn).
local function OpenSig()
    ns.Sources.RecordProfessions(ns.db)
    local skills = type(ns.db.professions) == "table" and ns.db.professions[UnitName("player")] or {}
    local parts = {}
    for id, rank in pairs(skills) do parts[#parts + 1] = id .. "=" .. rank end
    table.sort(parts)
    return table.concat({ InputSig(), date("%Y-%m-%d"), table.concat(parts, ",") }, "#")
end
OpenSig = Measure.Timed("OpenSig", OpenSig)
local lastOpen
-- (true: something the route reads changed while the window was closed (prices, a quest
-- turned in, an item or recipe that came in late): the next opening works it out again)
local stale = false
local staleWhy -- (why it was set last, for the dump: Measure)

local function SetStale(why)
    stale, staleWhy = true, why or "?"
    Measure.Stale(staleWhy)
end

-- Which parts of OpenSig's `a` and `b` differ ("input", "day", "professions"),
-- for the dump: split from the end, as the input part may hold "#".
local function SigDiff(a, b)
    local input, day, skills = (a or ""):match("^(.*)#([^#]*)#([^#]*)$")
    local input2, day2, skills2 = (b or ""):match("^(.*)#([^#]*)#([^#]*)$")
    local out = {}
    if input ~= input2 then out[#out + 1] = "input" end
    if day ~= day2 then out[#out + 1] = "day" end
    if skills ~= skills2 then out[#out + 1] = "professions" end
    return table.concat(out, ", ")
end

-- Asks an open window for another run after a while: for what came in after
-- the route was worked out (an item, a recipe's pattern). `onRun`, if given,
-- is called as that run is made; `why` says what came in, for the dump.
-- While one is waited for, a call does nothing.
local LATE_WAIT = 10
local late = false
local function Later(onRun, why)
    if late then return end
    late = true
    why = "later: " .. (why or "?")
    C_Timer.After(LATE_WAIT, function()
        late = false
        if not ns.UI.IsShown() then SetStale(why) return end
        if onRun then onRun() end
        Core.Refresh(nil, why)
    end)
end

-- (the crafting addon reads a profession's patterns only once asked: where
-- it tells when its answers change (craftingFollowed: Sources.WatchCrafting)
-- an open window runs again then; else at most this many later runs a
-- session wait for it, counted when one is made, not when the window was
-- closed by then)
local PATTERN_RUNS = 3
local patternRuns = 0
local craftingFollowed = false

-- Follows the crafting addon's changes once it can tell them: asked on each
-- run until then, as SkillUp Forever runs its files from its own
-- PLAYER_LOGIN, or later. When a run may count more, an open window runs
-- again after a while, a closed one on its next opening (Later).
local function FollowCrafting()
    if craftingFollowed then return end
    craftingFollowed = ns.Sources.WatchCrafting(function() Later(nil, "crafting changed") end)
end

local function Work()
    local started = GetTime()
    stale = false
    Core.status, Core.error = "working", nil
    Core.timing = {}
    ns.Sources.StartRun()
    FollowCrafting()
    if not (items and itemsWhole) then Scan() end
    offering = Core.WantsOffers()
    ScanAuction()
    Core.timing.scan = GetTime() - started
    local all = Lines()
    if not all[1] then
        Core.status = "missing"
        Core.Dump()
        ns.UI.Update()
        return
    end
    local lines = Selected(all)
    local average = #lines > 1 and ns.db.specMix == "average"
    lastSig, lastLines, lastOpen = InputSig(), lines, OpenSig()
    local level = UnitLevel("player")
    local cap = (GetMaxPlayerLevel and GetMaxPlayerLevel()) or 60
    local twink = Core.Twink()
    local maxLevel = twink or math.min(cap, level + ns.db.ahead)
    local weightsTo, caches, labels, signature = cap, {}, {}, Scores.Signature()
    for n, line in ipairs(lines) do
        local how, toLevel = Open(line, signature)
        caches[n] = line.key .. " " .. how
        labels[n] = line.label
        -- (a twink's set is scored by the weights of its level)
        if twink and ns.Twink.Shift(line, twink) then toLevel = math.max(toLevel or cap, twink) end
        weightsTo = math.min(weightsTo, toLevel or cap)
    end
    Core.timing.cache = table.concat(caches, "; ")
    ns.Sources.RecordProfessions(ns.db)
    local scoring = GetTime()
    Score(lines, maxLevel)
    Core.progress, Core.progressShown = nil, nil
    Core.timing.score = GetTime() - scoring
    -- The route shows with what has loaded, and again as the rest comes in:
    -- each item still loading is scored when the game says it has arrived
    -- (ItemEvent), in batches. It is complete once nothing more can be scored:
    -- nothing has for QUIET seconds, and what is left is set aside (mostly
    -- items this realm doesn't have, which the game takes minutes to refuse).
    local quiet = GetTime()
    while true do
        Measure.Pass()
        local building = GetTime()
        -- (a route per spec line, the first line first at the quests; several: as one list)
        -- (with specMix "average", one route for them all: Average)
        local routes, quests, missed, skipped, steps = {}, {}, {}, {}, nil
        if average then
            steps, missed[1], skipped[1] = Average(lines, level, maxLevel, quests)
        else
            for n, line in ipairs(lines) do routes[n], missed[n], skipped[n] = Build(line, level, maxLevel, quests) end
            steps = #lines > 1 and Merge(routes, lines) or routes[1]
            if missed[1] and #lines > 1 then missed = { Merge(missed, lines) } end
            if #lines > 1 then skipped = { Merge(skipped, lines) } end
        end
        if twink then ns.Enchants.Attach(steps, lines, twink, Core.Swaps()) end
        local offers = offering and Offers(lines[1], level, maxLevel) or nil
        Core.timing.build = GetTime() - building -- (the last one's)
        Core.result = {
            steps = steps,
            missed = missed[1], -- (with auctionMissed: what the price caps leave out now and in the next levels, as steps)
            skipped = skipped[1], -- (what the levels rule skips now, as steps)
            offers = offers, -- (while wanted: what the auction house has now, by slot group: Route.Offers)
            level = level,
            maxLevel = maxLevel,
            twink = twink, -- (the steps are its final set, not a route)
            weightsTo = weightsTo, -- steps past it: provisional
            loading = Count(pending),
            complete = not next(pending),
            specs = labels,
            several = #lines > 1,
            average = average, -- (one route for the specs, by their mean scores)
        }
        Core.status = "done"
        ns.UI.Update()
        if not next(pending) then break end
        -- (a first one is kept before it is complete: a /reload may come sooner)
        if not ns.Others.Route(UnitName("player")) then ns.Others.Save(Core.result) end
        while next(pending) and not next(arrived) and GetTime() - quiet < QUIET do coroutine.yield() end
        if not next(arrived) then
            -- (one only waited for to tell its level, vendor's kind or binding
            -- is remembered as missing, so that later sessions don't wait for
            -- it again)
            for id in pairs(pending) do
                pending[id] = nil
                if asked[id] then Missing()[id] = true else gaveUp[id] = true end
            end
        else
            Wait(BATCH_WAIT)
            -- (one by one: a new run may take this one's place between two)
            while next(arrived) do
                local id = next(arrived)
                arrived[id] = nil
                if pending[id] then
                    ScoreOne(itemById[id], lines)
                    if pending[id] then
                        -- (the game says it has it and the BiS addon still can't read it: twice,
                        -- then it counts as missing; asking again would go round for ever)
                        tries[id] = (tries[id] or 0) + 1
                        if tries[id] >= 2 then pending[id], Missing()[id] = nil, true end
                    else
                        quiet = GetTime()
                    end
                end
                Breathe()
            end
        end
    end
    ns.Others.Save(Core.result)
    -- (recipes whose pattern was still being read: counted on a later run. Not tested in game)
    if not craftingFollowed and ns.Sources.PatternsWaiting() and patternRuns < PATTERN_RUNS then
        Later(function() patternRuns = patternRuns + 1 end, "patterns waiting")
    end
    Core.timing.total = GetTime() - started
    Core.Dump()
end

-- Stops the running job where it is; the new one does its work again, but for
-- what is kept as it goes (scores, prices, what the sources say).
local function Cancel()
    job, scanning, Core.progress, Core.progressShown = nil, false, nil, nil
    driver:SetScript("OnUpdate", nil)
end

-- Works the route out again (`fresh`: scores too) and shows it. A run under
-- way is for settings or gear that may have changed since: the new one takes
-- its place at once (but for the scan of the items, which is for any).
-- `why`: what asked for it, for the dump (Measure).
function Core.Refresh(fresh, why)
    if not Ready() then
        Core.status = "missing"
        Core.Dump()
        ns.UI.Update()
        return
    end
    if fresh then
        Cancel()
        stores, pending, tries, gaveUp, arrived, asked, statsAsked = {}, {}, {}, {}, {}, {}, {}
        variantScores = {}
        Cache().scores[UnitName("player")] = nil
    end
    if not scanning then
        Cancel()
        job = coroutine.create(Work)
        driver:SetScript("OnUpdate", Step)
        Measure.Run(why)
    end
    -- (said at once: the last route stays up, but it is no longer the one asked for)
    local shown = Core.result and (Core.status == "done" or Core.status == "working")
    Core.status = "working"
    if shown then ns.UI.Progress() else ns.UI.Update() end
end

-- Opening the window, or the auction house's tab: the last route stays when nothing it was worked out
-- from has changed since (Stale, OpenSig), and a run still going goes on;
-- else, or when it lacks the offers now wanted, it is worked out again.
function Core.Open()
    local lacking = Core.WantsOffers() and not offering
    if job and not lacking then return end
    -- (the clauses in order, OpenSig last: it notes the professions)
    local why
    if Core.status ~= "done" then
        why = Core.status == "idle" and "first open" or ("open, status " .. tostring(Core.status))
    elseif stale then
        why = "stale: " .. tostring(staleWhy)
    elseif not Ready() then
        why = "not ready"
    elseif lacking then
        why = "offers wanted"
    else
        local sig = OpenSig()
        if sig == lastOpen then return end
        why = "open signature changed: " .. SigDiff(sig, lastOpen)
    end
    Core.Refresh(nil, why)
end
Core.Open = Measure.Timed("Core.Open", Core.Open)

-- Something the route reads changed while the window is closed: the next
-- opening works it out again. `why`: what changed, for the dump.
function Core.Stale(why)
    SetStale(why)
end

-- Something the BiS addon follows changed (gear, bags, item data loading,
-- weights...): works the route out again only if it would come out different.
function Core.Changed()
    if not Ready() or InputSig() == lastSig then return end
    Core.Refresh(nil, "input signature changed")
end
Core.Changed = Measure.Timed("Core.Changed", Core.Changed)

local function Default(key)
    local v = Core.DEFAULTS[key]
    if type(v) == "table" then ns.db[key] = {} else ns.db[key] = v end
end

-- Puts settings back to their defaults (caches and notes stay): those of
-- `keys` (a list of Core.DEFAULTS' keys), or without it every one and this
-- character's choice of specs. The settings in use: this character's own
-- while its switch is on, which stays as it is.
function Core.Defaults(keys)
    if keys then
        for _, k in ipairs(keys) do Default(k) end
        return
    end
    for k in pairs(Core.DEFAULTS) do Default(k) end
    Character().specs = {}
end

-- Whether setting `key` isn't its default; for a list or a set, whether
-- it holds anything (their defaults are empty).
function Core.Differs(key)
    local value, default = ns.db[key], Core.DEFAULTS[key]
    if type(default) == "table" then return type(value) == "table" and next(value) ~= nil end
    return value ~= default
end

-- Forgets every cache and starts over.
function Core.Reset()
    if not ns.db then return end
    Cancel()
    ns.db.cache = nil
    ns.Sources.Forget()
    items, itemsWhole = nil, false
    Core.Refresh(true, "reset")
end

---------------------------------------------------------------- settings and the dump

-- Whose settings: the account's, or this character's own.

local raw  -- TiboGearRouteDB
local char -- this character's entry of raw.chars, once its name is known; false: it has none

-- Gives copy `settings` the default of each key of Core.OWN it lacks or
-- holds in another type (a copy made by an older version).
local function Fill(settings)
    for k in pairs(Core.OWN) do
        local v = Core.DEFAULTS[k]
        if type(settings[k]) ~= type(v) then settings[k] = type(v) == "table" and {} or v end
    end
end

-- This character's own settings while its switch is on, else nil. The name
-- may not be known yet at ADDON_LOADED: until it is, the account's are read.
-- Not tested in game.
local function Mine()
    if char == nil then
        local name = UnitName("player")
        if not name or name == "" or name == UNKNOWNOBJECT then return nil end
        local entry = type(raw.chars) == "table" and raw.chars[name]
        char = type(entry) == "table" and entry or false
        if char and char.own and type(char.settings) == "table" then Fill(char.settings) end
    end
    return char and char.own and type(char.settings) == "table" and char.settings or nil
end

-- ns.db: a key of Core.OWN read and written in this character's copy while
-- its switch is on; every other key, and every key while it is off, in
-- TiboGearRouteDB. (Empty itself: every read and write goes through here.)
local function Proxy()
    return setmetatable({}, {
        __index = function(_, k)
            local mine = Core.OWN[k] and Mine()
            if mine then return mine[k] end
            return raw[k]
        end,
        __newindex = function(_, k, v)
            local mine = Core.OWN[k] and Mine()
            if mine then mine[k] = v else raw[k] = v end
        end,
    })
end

-- Whether this character uses its own settings.
function Core.Own()
    return ns.db ~= nil and Mine() ~= nil
end

-- Turns this character's own settings on or off. Its copy starts as the
-- account's settings the first time; after that it is kept, on or off.
function Core.SetOwn(on)
    local entry = Character()
    if on then
        if type(entry.settings) ~= "table" then
            entry.settings = {}
            for k in pairs(Core.OWN) do
                local v = raw[k]
                if type(v) == "table" then -- (sets of keys: dungeonsOff, slotsOff)
                    local copy = {}
                    for key, value in pairs(v) do copy[key] = value end
                    v = copy
                end
                entry.settings[k] = v
            end
        end
        Fill(entry.settings)
    end
    entry.own = on and true or nil
    char = entry
end

local function ItemName(id)
    return id and (Info(id) or ns.Catalog.Name(id) or ("item " .. id)) or "-"
end

-- Vendor gear by kind, with a few of each, for the dump: is each told apart
-- right? It asks every item's vendors: only for /tgr debug, and kept.
local vendorGear = {}
local function VendorGear()
    local out, kinds = {}, {}
    local faction = UnitFactionGroup("player") == "Horde" and "H" or "A"
    for _, item in ipairs(Ready() and items or {}) do
        local kind, npc, unsure = ns.Sources.VendorKind(item.id, faction)
        if kind then
            kind = unsure and "notLoaded" or kind
            kinds[kind] = (kinds[kind] or 0) + 1
            if kinds[kind] <= 8 then
                out[#out + 1] = ("%s: %d %s | %s <%s>"):format(kind, item.id, ItemName(item.id),
                    tostring(ns.VendorSource.Name(npc)), tostring(ns.VendorSource.Title(npc)))
            end
        end
    end
    vendorGear = { sample = out, kinds = kinds }
end

-- Writes what the last run saw to ns.db.debug: the game saves it to
-- WTF/Account/<account>/SavedVariables/TiboGearRoute.lua on /reload or logout.
-- `whole`: with the vendor gear (VendorGear).
function Core.Dump(whole)
    if not ns.db then return end
    if whole then VendorGear() end
    local wearable, judged = 0, 0
    local store = lastLines[1] and stores[lastLines[1].key]
    for _, s in pairs(store and store.items or {}) do
        judged = judged + 1
        if s then wearable = wearable + 1 end
    end
    local specs = {}
    for n, line in ipairs(lastLines) do specs[n] = line.key end
    local settings = {}
    for k in pairs(Core.DEFAULTS) do settings[k] = ns.db[k] end
    local function StepLines(steps)
        local out = {}
        for i, s in ipairs(steps or {}) do
            local src = s.source
            -- (a skipped one: the better one it waits for, and when)
            local lasts = s.betterLevel and ("better L%d %s (%d)"):format(s.betterLevel, ItemName(s.betterId), s.betterId)
                or ("until " .. tostring(s.untilLevel))
            out[i] = ("L%d %s %s (%d%s) %.1f <- %s (%s) %.1f | %s L%d %s | %s"):format(s.level, s.group,
                s.suffix and Info(ns.Sources.ItemString(s.id, s.suffix)) or ItemName(s.id), s.id,
                s.suffix and (" suffix " .. s.suffix) or "", s.score, ItemName(s.prevId), tostring(s.prevId), s.prevScore,
                src.type, src.level, tostring(src.name or src.boss or src.by or src.profession or src.recipe or src.price or src.where), lasts)
            -- (a craft's materials' cost, when known)
            if src.type == "craft" and src.price then out[i] = ("%s | materials %d"):format(out[i], src.price) end
            -- (several specs: which ones plan it, each at its level)
            for _, own in ipairs(s.specs or {}) do out[i] = ("%s | %s L%d"):format(out[i], own.label, own.level) end
            local e = s.enchant
            if e then
                out[i] = ("%s | enchant %d %+.1f, price %s%s"):format(out[i], e.spell, e.score, tostring(e.price),
                    e.done and ", done" or e.other and ", another on it" or "")
            end
            -- (a twink's: what else could go there)
            for _, a in ipairs(s.alternatives or {}) do
                out[i] = ("%s | or %s (%d) %+.1f %s %s"):format(out[i], ItemName(a.id), a.id, a.diff, a.source.type,
                    a.original and "original" or tostring(a.easier))
            end
        end
        return out
    end
    local route = StepLines(Core.result and Core.result.steps)
    -- (a sample of what was set aside: is the game missing them, or only slow?)
    local sample, ids = {}, {}
    for id in pairs(gaveUp) do ids[#ids + 1] = id end
    for i = 1, #ids, math.max(1, math.floor(#ids / 15)) do
        local id = ids[i]
        local _, _, _, loc = Instant(id)
        local cached = C_Item and C_Item.IsItemDataCachedByID and C_Item.IsItemDataCachedByID(id)
        local score, loading = Scores.Score(id)
        sample[#sample + 1] = ("%d %s %s cached=%s score=%s/%s tries=%s"):format(id, ItemName(id),
            tostring(loc), tostring(cached), tostring(score), tostring(loading), tostring(tries[id]))
    end
    local addons = {}
    for i, a in ipairs(ns.Sources.Addons()) do addons[i] = ("%s: %s %s"):format(a.name, a.state, tostring(a.version)) end
    local vetoed = {}
    for key in pairs(ns.db and Core.Vetoed() or {}) do
        vetoed[#vetoed + 1] = ("%s %s"):format(tostring(key), ItemName(tonumber(key) or tonumber(key:match("^%d+"))))
    end
    local catalog = ns.Catalog.Ids()
    local timing = Core.timing or {}
    Measure.Into(timing)
    ns.db.debug = {
        vetoed = vetoed,
        multiSpec = ns.db.multiSpec,
        specMix = ns.db.specMix,
        auction = Core.auction,
        owned = Core.owned, -- (gear in the bags and kept from the bank, and how many candidates it made for the last spec)
        addons = addons,
        vendorSample = vendorGear.sample,
        vendorKinds = vendorGear.kinds,
        setAsideSample = sample,
        at = date("%Y-%m-%d %H:%M:%S"),
        character = UnitName("player"),
        status = Core.status,
        complete = Core.result and Core.result.complete or false,
        progress = Core.progress,
        lastCommand = ns.db.lastCommand,
        error = Core.error,
        timing = timing, -- (the last run's, and the session's: Measure.lua)
        scoresApi = Scores.ApiVersion() or "missing",
        catalogItems = catalog and #catalog or "missing",
        dungeons = ns.Sources.Has("dungeons"),
        crafting = ns.Sources.Has("crafting"),
        sources = Ready() and ns.Sources.Counts() or nil,
        specs = specs,
        itemsWithSource = items and #items or 0,
        judged = judged,
        wearable = wearable,
        loading = Count(pending),
        setAside = Count(gaveUp),
        missing = Count(Missing()),
        untold = Core.untold,
        weightsTo = Core.result and Core.result.weightsTo,
        twink = Core.Twink(),
        lean = Core.Lean(), -- (a twink's: how far its set leans to Stamina)
        twinkStats = Core.Twink() and { asked = Count(statsAsked), known = ns.Twink.Known() } or nil, -- (items: AtTwink)
        heavierArmorFrom = Core.heavyFrom,
        settings = settings, -- (those in use)
        ownSettings = Core.Own(), -- (whether they are this character's own)
        route = route,
        missed = StepLines(Core.result and Core.result.missed), -- (what the price caps leave out now and in the next levels)
        skipped = StepLines(Core.result and Core.result.skipped), -- (what the levels rule skips now)
    }
end
Core.Dump = Measure.Timed("Core.Dump", Core.Dump)

-- The game's answer about item `id` (GET_ITEM_INFO_RECEIVED, ITEM_DATA_LOAD_RESULT).
-- One the running job waits for goes to its next batch. One the game doesn't
-- have is remembered as missing (Missing), so no later session asks for it.
-- One set aside or called missing that has loaded after all is scored on the
-- next run, which an open window asks for after a while (Later).
local function ItemEvent(id, success)
    if not (ns.db and itemById[id]) then return end
    local missing = Missing()
    if not success then
        if pending[id] or gaveUp[id] then
            missing[id], pending[id], gaveUp[id] = true, nil, nil
        end
        return
    end
    local _, level = ns.Sources.Facts(id) -- (read now: the game may have dropped it by the next Build)
    for item in pairs(statsAsked[id] or {}) do ns.Twink.Read(item) end
    local other = level and guessed[id] and level ~= guessed[id]
    if other then Levels()[id] = level end
    if level then guessed[id] = nil end
    if pending[id] then
        arrived[id] = true
        return
    end
    if other then Later(nil, "item of another level") end
    if (tries[id] or 0) >= 2 or not (gaveUp[id] or missing[id]) then return end
    gaveUp[id], missing[id] = nil, nil
    Later(nil, "item loaded late")
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("GET_ITEM_INFO_RECEIVED")
loader:RegisterEvent("ITEM_DATA_LOAD_RESULT")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGOUT")
loader:RegisterEvent("BANKFRAME_OPENED")
loader:RegisterEvent("BANKFRAME_CLOSED")
loader:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
loader:RegisterEvent("BAG_UPDATE_DELAYED")
local bankOpen = false
loader:SetScript("OnEvent", function(_, event, name, success)
    if event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then ItemEvent(name, success) return end
    -- (bags or bank changed: what the character has may give another route)
    if event == "BANKFRAME_OPENED" or event == "BANKFRAME_CLOSED" or event == "PLAYERBANKSLOTS_CHANGED"
        or event == "BAG_UPDATE_DELAYED" then
        if event == "BANKFRAME_OPENED" then bankOpen = true elseif event == "BANKFRAME_CLOSED" then bankOpen = false end
        if not ns.db then return end
        if bankOpen then SaveBank() end
        if ns.UI.IsShown() then Core.Changed() end
        return
    end
    -- (a /reload mid-run still leaves a dump saying how far it got; a session
    -- that never ran it keeps the last run's dump)
    if event == "PLAYER_LOGOUT" then
        if ns.db then ns.Sources.RecordProfessions(ns.db) end
        if Core.status ~= "idle" then Core.Dump() end
        return
    end
    if name ~= "TiboGearRoute" then return end
    TiboGearRouteDB = type(TiboGearRouteDB) == "table" and TiboGearRouteDB or {}
    raw, char = TiboGearRouteDB, nil
    ns.db = Proxy()
    for k, v in pairs(Core.DEFAULTS) do
        if type(raw[k]) ~= type(v) then
            if type(v) == "table" then raw[k] = {} else raw[k] = v end
        end
    end
end)
