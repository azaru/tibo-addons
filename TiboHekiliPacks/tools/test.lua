-- Offline test: runs the addon against the priorities the installed Hekili
-- Forever ships, with a few stubs for the game.
-- Usage (from the addon's folder, needs LuaJIT or Lua 5.1):
--   luajit tools/test.lua "<path to Interface/AddOns>"
-- License: GPL-3.0-or-later.
local ADDONS = assert(arg[1], "path to Interface/AddOns"):gsub("/*$", "/")

strmatch, strfind, strsub, strlen, strbyte, strchar, format, gsub, tinsert, tconcat =
    string.match, string.find, string.sub, string.len, string.byte, string.char, string.format, string.gsub,
    table.insert, table.concat
geterrorhandler = function() return print end
dofile(ADDONS .. "Hekili/Libs/LibStub/LibStub.lua")
dofile(ADDONS .. "Hekili/Libs/LibDeflate/LibDeflate.lua")
dofile(ADDONS .. "Hekili/Libs/AceSerializer-3.0/AceSerializer-3.0.lua")
local Deflate, Serializer = LibStub("LibDeflate"), LibStub("AceSerializer-3.0")

local function Read(path)
    local file = assert(io.open(path, "rb"))
    local text = file:read("*a")
    file:close()
    return text
end
local function Decode(text)
    local ok, value = Serializer:Deserialize(Deflate:DecompressDeflate(Deflate:DecodeForPrint(text:sub(8))))
    assert(ok, value)
    return value
end
local function Same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for k, v in pairs(a) do
        if not Same(v, b[k]) then
            return false
        end
    end
    for k in pairs(b) do
        if a[k] == nil then
            return false
        end
    end
    return true
end

local say = print
local failures = 0
local function Check(ok, what)
    if not ok then
        failures = failures + 1
        say("FAIL  " .. what)
    end
end

-- The built-ins of `class` as Hekili's RestoreDefaults leaves them in the profile.
local function BuiltIns(class)
    local packs, specs = {}, {}
    local source = Read(ADDONS .. "Hekili_" .. class .. "/" .. class .. ".lua")
    for name, date, text in source:gmatch('RegisterPack%(%s*"([^"]+)",%s*(%d+),%s*%[%[(.-)%]%]') do
        local pack = Decode((text:gsub("%s", ""))).payload
        pack.builtIn, pack.version, pack.date, pack.id = true, tonumber(date), tonumber(date), "builtin-" .. name
        packs[name] = pack
        specs[pack.spec] = true
    end
    assert(next(packs), "no priorities in Hekili_" .. class)
    return packs, specs
end

-- The addon's logic, loaded with the game stubbed (the window is tools/ui_smoke.lua's).
local ns = {}
do
    Hekili = { RestoreDefaults = function() end }
    hooksecurefunc = function(_, _, hook) ns.hook = hook end
    CreateFrame = function()
        return { RegisterEvent = function() end, SetScript = function() end }
    end
    GetLocale = function() return "enUS" end
    for _, file in ipairs({ "Locale.lua", "Recipes.lua", "Edits.lua", "Core.lua" }) do
        assert(loadfile(file))("TiboHekiliPacks", ns)
    end
end
-- ns.Sync on a fresh memory unless one is given; returns the names rebuilt (sorted) and whether there is news.
local function Sync(packs, class, specs, store)
    store = store or {}
    local before = {}
    for name, memory in pairs(store) do before[name] = memory.report end
    for _, memory in pairs(store) do memory.report = nil end
    local count, news = ns.Sync({ packs = packs }, store, class, specs)
    local names = {}
    for name, memory in pairs(store) do
        if memory.report then names[#names + 1] = name end
    end
    table.sort(names)
    assert(#names == count)
    return names, news, store
end
local function Gated(criteria, when)
    return criteria:sub(-#when - 3) == "&(" .. when .. ")"
end

-- Rogue: the same lists as the command line generator, and the built-ins untouched.
do
    local packs, specs = BuiltIns("Rogue")
    local before = ns.Copy(packs)
    local rebuilt, _, store = Sync(packs, "ROGUE", specs)
    Check(#rebuilt == 4, "rogue: 4 priorities rebuilt, got " .. #rebuilt)
    for name, pack in pairs(before) do
        Check(Same(pack, packs[name]), "rogue: built-in " .. name .. " unchanged")
    end
    for _, case in ipairs({
        { "Combat (wowsims.com)", "Combat + PvP stunlock", ns.lists.stunlock },
        { "Assassination (wowsims.com)", "Assassination + PvP stunlock", ns.lists.stunlock },
        { "Subtlety (wowsims.com)", "Subtlety + PvP stunlock", ns.lists.stunlock },
        { "Subtlety (wowsims.com)", "Subtlety + PvP Death Mark", ns.lists.deathmark },
    }) do
        local source, pack, list = before[case[1]], packs[case[2]], case[3]
        local lists = pack.lists
        Check(#lists.default == 2 and lists.default[1].list_name == "pvp" and lists.default[2].list_name == "pve",
            case[2] .. ": default calls pvp, then pve")
        -- pve: the built-in's default list, with Vanish off.
        Check(#lists.pve == #source.lists.default, case[2] .. ": pve has the built-in's lines")
        for index, entry in ipairs(source.lists.default) do
            local expected = ns.Copy(entry)
            if entry.action == "vanish" then expected.enabled = false end
            Check(Same(lists.pve[index], expected), case[2] .. ": pve line " .. index)
        end
        -- pvp: the built-in's defensive lines, then the recipe's list.
        local first = #lists.pvp - #list
        Check(first >= 3, case[2] .. ": pvp opens with the defensive lines")
        for index = 1, first do
            Check(lists.pvp[index].criteria:find("health.pct", 1, true), case[2] .. ": pvp line " .. index .. " is defensive")
        end
        for index, entry in ipairs(list) do
            local got = lists.pvp[first + index] or {}
            Check(got.action == entry.action and got.criteria == entry.criteria and got.enabled == true,
                case[2] .. ": pvp line " .. (first + index))
        end
        Check(lists.pvp[first + 1].action == "kick", case[2] .. ": Kick leads the pvp list")
        -- precombat: Stealth against a player, then the built-in's lines for everything else.
        Check(lists.precombat[1].action == "stealth" and #lists.precombat == #source.lists.precombat + 1,
            case[2] .. ": precombat opens with Stealth")
        for index = 2, #lists.precombat do
            Check(lists.precombat[index].criteria:find("!target.is_player||target.is_friendly", 1, true),
                case[2] .. ": precombat line " .. index .. " is PvE only")
        end
        -- every other list of the built-in is carried as it is
        for name, entries in pairs(source.lists) do
            if name ~= "default" and name ~= "precombat" then
                Check(Same(lists[name], entries), case[2] .. ": list " .. name .. " carried")
            end
        end
    end

    -- Nothing to do the second time; a new built-in version rebuilds and keeps the id.
    Check(#Sync(packs, "ROGUE", specs, store) == 0, "rogue: second run rebuilds nothing")
    packs["Combat + PvP stunlock"].id = "custom-kept"
    packs["Combat (wowsims.com)"].version = packs["Combat (wowsims.com)"].version + 1
    rebuilt = Sync(packs, "ROGUE", specs, store)
    Check(#rebuilt == 1 and rebuilt[1] == "Combat + PvP stunlock", "rogue: only Combat rebuilt after its version changed")
    Check(packs["Combat + PvP stunlock"].id == "custom-kept", "rogue: the priority keeps its id")
    Check(packs["Combat + PvP stunlock"].builtIn == false, "rogue: the priority is not a built-in")
    -- Another class's recipes do not run.
    Check(#Sync(BuiltIns("Rogue"), "WARRIOR", specs) == 0, "rogue built-ins, warrior login: nothing")
end

-- The player's edits survive a new built-in. The "old" built-in is the shipped Combat with three lines as an
-- earlier version might have had them: Riposte and Berserking with other conditions, and no Kick.
do
    local packs, specs = BuiltIns("Rogue")
    local SOURCE, NAME = "Combat (wowsims.com)", "Combat + PvP stunlock"
    local new = packs[SOURCE]
    local old = ns.Copy(new)
    old.version = new.version - 1
    local function Find(list, action)
        for index, entry in ipairs(list) do
            if entry.action == action then return entry, index end
        end
    end
    Find(old.lists.default, "riposte").criteria = "old.riposte"
    Find(old.lists.default, "berserking").criteria = "old.berserking"
    table.remove(old.lists.default, select(2, Find(old.lists.default, "kick")))
    packs[SOURCE] = old
    local _, _, store = Sync(packs, "ROGUE", specs)
    local lists = packs[NAME].lists
    for _, status in ipairs(ns.Status({ packs = packs }, store, "ROGUE", specs)) do
        Check(#status.edits == 0, "edits: none in " .. status.name .. " as generated")
    end

    -- The player's edits, made as Hekili's editor would: in the priority's own tables.
    Find(lists.pve, "garrote").criteria = "mine.garrote" -- a line the new version leaves alone
    Find(lists.pve, "riposte").criteria = "mine.riposte" -- a line the new version changes
    Find(lists.pve, "berserking").enabled = false -- switched off; the new version changes it
    local _, cheap = Find(lists.pvp, "cheap_shot")
    table.insert(lists.pvp, cheap + 1, { action = "sprint", criteria = "mine.sprint", enabled = true }) -- added
    table.remove(lists.pvp, select(2, Find(lists.pvp, "blind"))) -- deleted
    local shank, at = Find(lists.pvp, "shank")
    table.remove(lists.pvp, at)
    lists.pvp[#lists.pvp + 1] = shank -- moved to the end
    lists.mine = { { action = "kick", criteria = "mine.list", enabled = true } } -- a list of their own
    local edited = ns.Copy(lists)

    packs[SOURCE] = new
    local rebuilt, news = Sync(packs, "ROGUE", specs, store)
    lists = packs[NAME].lists
    local memory = store[NAME]
    Check(news and #rebuilt == 1 and rebuilt[1] == NAME, "edits: rebuilt on the new version")
    Check(Same(memory.report.added, { "kick" }), "edits: the report says Hekili added Kick")
    Check(Find(lists.pve, "kick") ~= nil, "edits: the new Kick line is in pve")
    Check(Find(lists.pve, "garrote").criteria == "mine.garrote", "edits: the edit on an untouched line is back")
    local berserking = Find(lists.pve, "berserking")
    Check(berserking.enabled == false and berserking.criteria == Find(new.lists.default, "berserking").criteria,
        "edits: a line switched off stays off, with Hekili's new condition")
    Check(Same(lists.pvp, edited.pvp), "edits: the pvp list is as the player left it (added, deleted, moved)")
    Check(Same(lists.mine, edited.mine), "edits: the player's own list is kept")
    Check(Find(lists.pve, "riposte").criteria == Find(new.lists.default, "riposte").criteria,
        "edits: a line both changed has Hekili's version")
    Check(#memory.pending == 1 and memory.pending[1].reason == "changed"
        and memory.pending[1].edit.entry.criteria == "mine.riposte"
        and memory.pending[1].theirs.criteria == Find(new.lists.default, "riposte").criteria,
        "edits: and waits for the player, with both versions")
    Check(memory.report.kept == #ns.Edits.Diff(memory.baseline, lists), "edits: the report counts the edits put back")

    -- The same built-in again (a new version number only): the pending edit is still pending, the rest unchanged.
    local was = ns.Copy(lists)
    new.version = new.version + 1
    Sync(packs, "ROGUE", specs, store)
    Check(Same(packs[NAME].lists, was), "edits: a rebuild on the same lines changes nothing")
    Check(#store[NAME].pending == 1, "edits: the pending edit is still pending")

    -- The player's answers.
    ns.Answer({ packs = packs }, store, NAME, 1, true)
    Check(Find(packs[NAME].lists.pve, "riposte").criteria == "mine.riposte" and #store[NAME].pending == 0,
        "edits: 'mine' puts the player's line in")
    Check(packs[NAME].profile:find("mine.riposte", 1, true), "edits: the priority's text follows")
    new.version = new.version + 1
    Sync(packs, "ROGUE", specs, store)
    Check(Find(packs[NAME].lists.pve, "riposte").criteria == "mine.riposte" and #store[NAME].pending == 0,
        "edits: and it survives the next rebuild")
    ns.Discard({ packs = packs }, store, NAME)
    Check(Same(packs[NAME].lists, store[NAME].baseline), "edits: discarding leaves the priority as generated")
    Check(Find(packs[NAME].lists.pve, "riposte").criteria == Find(new.lists.default, "riposte").criteria,
        "edits: with Hekili's lines")

    -- An added line whose neighbour is gone, and "not mine".
    local list = packs[NAME].lists.pve
    local _, at2 = Find(list, "kick")
    table.insert(list, at2 + 1, { action = "feint", criteria = "mine.feint", enabled = true })
    table.remove(new.lists.default, select(2, Find(new.lists.default, "kick")))
    new.version = new.version + 1
    Sync(packs, "ROGUE", specs, store)
    Check(#store[NAME].pending == 1 and store[NAME].pending[1].reason == "gone" and not Find(packs[NAME].lists.pve, "feint"),
        "edits: a line added after one that is gone waits")
    Check(Same(store[NAME].report.dropped, { "kick" }), "edits: the report says Hekili dropped Kick")
    ns.Answer({ packs = packs }, store, NAME, 1, false)
    Check(#store[NAME].pending == 0 and not Find(packs[NAME].lists.pve, "feint"), "edits: 'not mine' drops it")
end

-- A new version that adds a line with the action of one the player edited, above it: the edits stay on the
-- player's line. The shipped Combat has two Hemorrhage lines; the "old" one here has only the second.
do
    local SOURCE, NAME = "Combat (wowsims.com)", "Combat + PvP stunlock"
    local function Find(list, action, nth)
        for index, entry in ipairs(list) do
            if entry.action == action then
                nth = (nth or 1) - 1
                if nth == 0 then return entry, index end
            end
        end
    end
    -- `alter`: the old version's Hemorrhage line also had another condition.
    local function Scenario(alter, edit)
        local packs, specs = BuiltIns("Rogue")
        local new = packs[SOURCE]
        assert(Find(new.lists.default, "hemorrhage", 2) and not Find(new.lists.default, "hemorrhage", 3), "two Hemorrhage lines")
        local old = ns.Copy(new)
        old.version = new.version - 1
        table.remove(old.lists.default, select(2, Find(old.lists.default, "hemorrhage")))
        if alter then Find(old.lists.default, "hemorrhage").criteria = "old.hemorrhage" end
        packs[SOURCE] = old
        local _, _, store = Sync(packs, "ROGUE", specs)
        edit(packs[NAME].lists.pve)
        packs[SOURCE] = new
        Sync(packs, "ROGUE", specs, store)
        local pve = packs[NAME].lists.pve
        return pve, store[NAME].pending, Find(new.lists.default, "hemorrhage"), Find(new.lists.default, "hemorrhage", 2), packs, store
    end

    -- The player's line is still as it was: found by what it says, whatever its place.
    local pve, pending, added, theirs = Scenario(false, function(list) Find(list, "hemorrhage").enabled = false end)
    Check(#pending == 0 and Same(Find(pve, "hemorrhage"), added) and Find(pve, "hemorrhage", 2).enabled == false,
        "shift: switching off stays on the player's line")
    pve, pending = Scenario(false, function(list) table.remove(list, select(2, Find(list, "hemorrhage"))) end)
    Check(#pending == 0 and Same(Find(pve, "hemorrhage"), added) and not Find(pve, "hemorrhage", 2),
        "shift: deleting deletes the player's line")
    pve, pending = Scenario(false, function(list) Find(list, "hemorrhage").criteria = "mine" end)
    Check(#pending == 0 and Same(Find(pve, "hemorrhage"), added) and Find(pve, "hemorrhage", 2).criteria == "mine",
        "shift: a change stays on the player's line")
    pve, pending = Scenario(false, function(list)
        table.insert(list, select(2, Find(list, "hemorrhage")) + 1, { action = "feint", criteria = "mine", enabled = true })
    end)
    local _, second = Find(pve, "hemorrhage", 2)
    Check(#pending == 0 and pve[second + 1].action == "feint", "shift: an added line follows the player's line")

    -- The player's line changed too: nothing tells the two apart, so nothing is touched and the edit waits.
    for _, case in ipairs({
        { "switching off", function(list) Find(list, "hemorrhage").enabled = false end, "unsure" },
        { "deleting", function(list) table.remove(list, select(2, Find(list, "hemorrhage"))) end, "unsure" },
        { "a change", function(list) Find(list, "hemorrhage").criteria = "mine" end, "unsure" },
        { "an added line", function(list)
            table.insert(list, select(2, Find(list, "hemorrhage")) + 1, { action = "feint", criteria = "mine", enabled = true })
        end, "gone" },
    }) do
        local packs, store
        pve, pending, added, theirs, packs, store = Scenario(true, case[2])
        Check(#pending == 1 and pending[1].reason == case[3], "shift, line changed: " .. case[1] .. " waits (" .. case[3] .. ")")
        Check(Same(Find(pve, "hemorrhage"), added) and Same(Find(pve, "hemorrhage", 2), theirs) and not Find(pve, "feint"),
            "shift, line changed: " .. case[1] .. " touches neither line")
        -- "mine" never overwrites a line: what there is of the player's goes to the end of the list.
        local size = #pve
        ns.Answer({ packs = packs }, store, NAME, 1, true)
        pve = packs[NAME].lists.pve
        Check(Same(Find(pve, "hemorrhage"), added) and Same(Find(pve, "hemorrhage", 2), theirs) and #store[NAME].pending == 0
            and #pve == size + (case[1] == "deleting" and 0 or 1), "shift, line changed: 'mine' for " .. case[1] .. " adds at the end")
    end
end

-- Tanks: only the gated lines differ from the built-in.
for _, case in ipairs({
    { "Paladin", "PALADIN", "Paladin Protection (contextual)", "precombat", "righteous_fury", 1,
        "group||talent.improved_righteous_fury.enabled||talent.iron_creed.enabled" },
    { "Warrior", "WARRIOR", "Warrior Protection (contextual)", "default", "sunder_armor", 3, "group||target.time_to_die>10" },
}) do
    local file, class, name, list, action, count, when = unpack(case)
    local packs, specs = BuiltIns(file)
    local source = packs["Protection (wowsims.com)"]
    local rebuilt, _, store = Sync(packs, class, specs)
    Check(#rebuilt == 1 and rebuilt[1] == name, class .. ": " .. name .. " rebuilt")
    local pack, gated = packs[name], 0
    for listName, entries in pairs(source.lists) do
        for index, entry in ipairs(entries) do
            local copy = pack and pack.lists[listName][index]
            if listName == list and entry.action == action then
                gated = gated + 1
                Check(copy and Gated(copy.criteria, when), class .. ": " .. action .. " line " .. index .. " gated")
                copy = copy and ns.Copy(copy)
                if copy then copy.criteria = entry.criteria end
            end
            Check(Same(copy, entry), class .. ": " .. listName .. " line " .. index .. " otherwise equal")
        end
    end
    Check(gated == count, class .. ": " .. count .. " gated lines, got " .. gated)

    -- The same built-in name bound to a spec this session lacks (another class's): nothing.
    local other = BuiltIns(file)
    Check(#Sync(other, class, {}) == 0, class .. ": a built-in of another class is left alone")

    -- A built-in that changed shape: the previous priority stays and a message says so.
    local kept = pack
    table.remove(source.lists[list], (function()
        for index, entry in ipairs(source.lists[list]) do
            if entry.action == action then return index end
        end
    end)())
    source.version = source.version + 1
    local again, news = Sync(packs, class, specs, store)
    Check(#again == 0, class .. ": a gate that no longer fits rebuilds nothing")
    Check(packs[name] == kept, class .. ": the previous priority stays")
    Check(news and store[name].error:find("expected " .. count, 1, true), class .. ": the reason is kept for the window")
    again, news = Sync(packs, class, specs, store)
    Check(#again == 0 and not news, class .. ": the same failure is not news twice")
end

-- A priority already under a recipe's name with no baseline here (an earlier tool's, an import, a copied Hekili
-- profile): its edits cannot be told, so it is kept under another name before the build replaces it.
do
    local SOURCE, NAME = "Protection (wowsims.com)", "Warrior Protection (contextual)"
    local KEPT = NAME .. " (before TiboHekiliPacks)"
    -- The warrior's built-ins with an earlier priority under NAME, the built-in with a line changed, and the names
    -- of `taken` already held. Returns the packs, the specs and the earlier priority as it was.
    local function Earlier(taken)
        local packs, specs = BuiltIns("Warrior")
        local earlier = ns.Copy(packs[SOURCE])
        earlier.builtIn, earlier.id, earlier.basedOn = false, "custom-earlier", SOURCE
        earlier.author, earlier.date = "An earlier tool", 20250101.12
        earlier.lists.default[1].criteria = "earlier.edit"
        packs[NAME] = earlier
        for _, name in ipairs(taken or {}) do
            packs[name] = { lists = {}, author = name }
        end
        return packs, specs, ns.Copy(earlier)
    end
    -- How many kept copies `packs` holds.
    local function Copies(packs)
        local count = 0
        for name in pairs(packs) do
            if name:find(" (before TiboHekiliPacks)", 1, true) then count = count + 1 end
        end
        return count
    end

    local packs, specs, was = Earlier()
    local rebuilt, news, store = Sync(packs, "WARRIOR", specs)
    local copy, pack, report = packs[KEPT] or {}, packs[NAME], store[NAME].report
    Check(news and #rebuilt == 1 and rebuilt[1] == NAME, "earlier priority: the recipe's priority is built")
    Check(Same(pack.lists, store[NAME].baseline) and not Same(pack.lists, was.lists),
        "earlier priority: the built one is in its place, as generated")
    Check(pack.id == "custom-earlier", "earlier priority: the built one keeps its id, so its setting values")
    Check(Same(copy.lists, was.lists) and copy.profile == was.profile,
        "earlier priority: kept as " .. KEPT .. ", with its lists")
    Check(copy.builtIn == false and copy.id == nil and copy.basedOn == NAME and copy.spec == was.spec
        and copy.author == was.author and copy.date == was.date,
        "earlier priority: the copy is made as Hekili's Copy Priority makes one")
    Check(report.copy == KEPT and report.from == nil and report.kept == 0, "earlier priority: the report names the copy")

    -- Remembered now: neither the next login nor a new built-in version makes another copy.
    Check(#Sync(packs, "WARRIOR", specs, store) == 0, "earlier priority: the second run rebuilds nothing")
    local copies = Copies(packs)
    packs[SOURCE].version = packs[SOURCE].version + 1
    rebuilt = Sync(packs, "WARRIOR", specs, store)
    Check(#rebuilt == 1 and Copies(packs) == copies and store[NAME].report.copy == nil,
        "earlier priority: a rebuild with a baseline makes no copy")

    -- The copy's name taken, and the next: the first number free.
    packs, specs, was = Earlier({ KEPT, KEPT .. " 2" })
    rebuilt, news, store = Sync(packs, "WARRIOR", specs)
    Check(Same((packs[KEPT .. " 3"] or {}).lists, was.lists) and store[NAME].report.copy == KEPT .. " 3"
        and Copies(packs) == 3, "earlier priority, name taken: kept as " .. KEPT .. " 3")
    Check(packs[KEPT].author == KEPT and packs[KEPT .. " 2"].author == KEPT .. " 2",
        "earlier priority, name taken: the priorities under those names are untouched")

    -- A build that failed leaves a memory without a baseline: the next build still keeps the earlier priority.
    packs, specs, was = Earlier()
    local default, index = packs[SOURCE].lists.default, nil
    for at, entry in ipairs(default) do
        if entry.action == "sunder_armor" then index = at end
    end
    local line = table.remove(default, index)
    rebuilt, news, store = Sync(packs, "WARRIOR", specs)
    Check(#rebuilt == 0 and store[NAME].error and Same(packs[NAME], was) and Copies(packs) == 0,
        "earlier priority, build failed: left as it was, no copy")
    table.insert(default, index, line)
    packs[SOURCE].version = packs[SOURCE].version + 1
    rebuilt, news, store = Sync(packs, "WARRIOR", specs, store)
    Check(#rebuilt == 1 and Same((packs[KEPT] or {}).lists, was.lists) and store[NAME].report.copy == KEPT,
        "earlier priority, after a failed build: kept by the next one")
end

-- The part that runs in game: the hook on Hekili's RestoreDefaults reloads Hekili and opens the window once,
-- and only after a rebuild.
do
    local packs, specs = BuiltIns("Rogue")
    local loads, embeds, notes = 0, 0, 0
    Hekili.DB = { profile = { packs = packs }, GetCurrentProfile = function() return "Default" end }
    Hekili.Class = { specs = specs }
    Hekili.LoadScripts = function() loads = loads + 1 end
    Hekili.EmbedPackOptions = function() embeds = embeds + 1 end
    UnitClass = function() return "Rogue", "ROGUE" end
    ns.Notify = function() notes = notes + 1 end
    ns.hook()
    Check(packs["Subtlety + PvP Death Mark"] ~= nil, "hook: the priorities are in the profile")
    Check(TiboHekiliPacksDB.Default["Subtlety + PvP Death Mark"].version ~= nil, "hook: remembered under the profile's name")
    Check(loads == 1 and embeds == 1 and notes == 1, "hook: Hekili reloaded and the window asked for, once")
    ns.hook()
    Check(loads == 1 and embeds == 1 and notes == 1, "hook: nothing the second time")
end

say(failures == 0 and "all checks passed" or (failures .. " check(s) failed"))
os.exit(failures == 0 and 0 or 1)
