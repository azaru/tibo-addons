-- Keeps the priorities of Recipes.lua built on Hekili Forever's current
-- built-in ones, with the player's own edits (Edits.lua) put back on top.
-- It runs after Hekili restores its defaults (login, profile change) and on
-- entering the world; a priority is rebuilt only when its built-in's version
-- or the recipes' revision differs from the one it was last built on. A
-- priority already under a recipe's name that it has no baseline of is kept
-- under another name before the first build replaces it.
-- What it remembers, per Hekili profile and priority (TiboHekiliPacksDB):
--   version, revision  what the priority was last built on
--   baseline           the lists as generated then, before the player's edits
--   actions            the built-in's actions then, to say what a new version adds or drops
--   pending            edits that could not go back by themselves (Edits.Apply)
--   report             what the last rebuild did, until the player has seen it:
--     from, to           the built-in's version before (nil: first build) and now
--     added, dropped     the actions the built-in gained and lost, sorted
--     kept               how many of the player's edits went back by themselves
--     copy               the name the priority found under this one's was kept as (nil: none)
--   error              why the last rebuild failed
-- License: GPL-3.0-or-later.
local addonName, ns = ...
local Copy, Edits = ns.Copy, ns.Edits

-- The SimC-style text Hekili keeps next to the lists (pack.profile).
local function Profile(lists)
    local lines, names = {}, {}
    for name in pairs(lists) do
        names[#names + 1] = name
    end
    table.sort(names)
    for _, name in ipairs(names) do
        for index, entry in ipairs(lists[name]) do
            local parts, keys = { entry.action }, {}
            for key in pairs(entry) do
                if key ~= "action" and key ~= "criteria" and key ~= "enabled" then
                    keys[#keys + 1] = key
                end
            end
            table.sort(keys)
            for _, key in ipairs(keys) do
                parts[#parts + 1] = (key == "list_name" and "name" or key) .. "=" .. tostring(entry[key])
            end
            if entry.criteria and entry.criteria ~= "" then
                parts[#parts + 1] = "if=" .. entry.criteria:gsub("||", "|")
            end
            lines[#lines + 1] = "actions" .. (name == "default" and "" or ("." .. name))
                .. (index == 1 and "=" or "+=/") .. table.concat(parts, ",")
        end
    end
    return table.concat(lines, "\n")
end

-- The recipe's priority, from a copy of the built-in `source`.
local function Build(recipe, source)
    local pack = Copy(source)
    recipe.build(pack)
    pack.builtIn, pack.id, pack.basedOn = false, nil, recipe.source
    pack.desc = recipe.desc:format(recipe.source)
    pack.author = addonName .. ", from " .. tostring(source.author)
    return pack
end

-- How many lines of each action the built-in `source` has.
local function Actions(source)
    local actions = {}
    for _, list in pairs(source.lists) do
        for _, entry in ipairs(list) do
            local action = tostring(entry.action)
            actions[action] = (actions[action] or 0) + 1
        end
    end
    return actions
end

-- The actions `now` has and `before` lacks, sorted.
local function Missing(before, now)
    local names = {}
    for action in pairs(now) do
        if not before[action] then
            names[#names + 1] = action
        end
    end
    table.sort(names)
    return names
end

-- Keeps `old`, the priority under `name` with no baseline here (an earlier
-- tool's, an import, a copied Hekili profile), in `packs` under another name:
-- "<name> (before TiboHekiliPacks)", then " 2", " 3"... while that is taken.
-- Returns that name. The copy is made as Hekili's Copy Priority button makes
-- one (read in its installed code: Options/Options.lua copyPack, and
-- ns.CopyPack and ns.PackID in Engine/Schema/Spec/Packs.lua): a deep copy,
-- not built-in, based on `name`, author and date kept, and no id, which
-- ns.PackID fills with a new one on first use. Hekili's button also copies the
-- priority's setting values to that id, through its private ns.PackID: here
-- they stay with `name`, and the copy starts on the defaults.
-- Not tested in game.
local function Keep(packs, name, old)
    local base = name .. " (before " .. addonName .. ")"
    local copyName, number = base, 1
    -- rawget: a plain read of a missing name makes a priority there (the
    -- profile's packs default to Hekili's template, `['**']`, Options.lua).
    while rawget(packs, copyName) ~= nil do
        number = number + 1
        copyName = base .. " " .. number
    end
    local copy = Copy(old)
    copy.builtIn, copy.id, copy.basedOn = false, nil, name
    packs[copyName] = copy
    return copyName
end

-- The recipes of `class` whose built-in is in `profile`, bound to one of
-- the specs in `specs`. The profile is shared by every character: a built-in
-- of the same name may be another class's, or one this session has not decoded.
local function Managed(profile, class, specs)
    local found = {}
    for _, recipe in ipairs(ns.recipes) do
        local source = recipe.class == class and rawget(profile.packs, recipe.source)
        if type(source) == "table" and source.builtIn and specs[source.spec] then
            found[#found + 1] = { recipe = recipe, source = source }
        end
    end
    return found
end

-- Rebuilds the stale priorities of `class` in `profile`; `store` is what the
-- addon remembers for that profile. Returns how many it rebuilt and whether
-- there is something new for the player to see.
function ns.Sync(profile, store, class, specs)
    local rebuilt, news = 0, false
    for _, managed in ipairs(Managed(profile, class, specs)) do
        local recipe, source = managed.recipe, managed.source
        local name = recipe.name
        local memory = store[name]
        local old = rawget(profile.packs, name)
        if type(old) ~= "table" then
            old = nil
        end
        if not (old and memory and memory.version == source.version and memory.revision == ns.REVISION) then
            local ok, pack = pcall(Build, recipe, source)
            if ok then
                -- Without a baseline its edits cannot be told: the whole priority is kept instead.
                local copy = old and not (memory and memory.baseline) and Keep(profile.packs, name, old) or nil
                -- The player's edits since the last build, and those still waiting from an earlier one.
                local edits = old and memory and memory.baseline and Edits.Diff(memory.baseline, old.lists) or {}
                for _, item in ipairs(memory and memory.pending or {}) do
                    edits[#edits + 1] = item.edit
                end
                local baseline = Copy(pack.lists)
                local pending = Edits.Apply(pack.lists, edits)
                pack.profile = Profile(pack.lists)
                pack.id = old and old.id or nil -- Hekili keys a priority's setting values by its id
                profile.packs[name] = pack
                local actions = Actions(source)
                store[name] = {
                    version = source.version, revision = ns.REVISION, baseline = baseline, actions = actions, pending = pending,
                    report = {
                        from = memory and memory.version, to = source.version,
                        added = memory and memory.actions and Missing(memory.actions, actions) or {},
                        dropped = memory and memory.actions and Missing(actions, memory.actions) or {},
                        kept = #edits - #pending, copy = copy,
                    },
                }
                rebuilt, news = rebuilt + 1, true
            else
                memory = memory or {}
                store[name] = memory
                news = news or memory.error ~= pack
                memory.error = pack
            end
        end
    end
    return rebuilt, news
end

-- The managed priorities of `class`, for the window: { name, source, memory,
-- edits }, with `edits` the player's edits now in the priority.
function ns.Status(profile, store, class, specs)
    local status = {}
    for _, managed in ipairs(Managed(profile, class, specs)) do
        local name = managed.recipe.name
        local memory, pack = store[name], rawget(profile.packs, name)
        if memory then
            status[#status + 1] = {
                name = name, source = managed.recipe.source, memory = memory,
                edits = memory.baseline and type(pack) == "table" and Edits.Diff(memory.baseline, pack.lists) or {},
            }
        end
    end
    return status
end

-- The player's answer to the pending edit `index` of the priority `name`.
function ns.Answer(profile, store, name, index, mine)
    local memory, pack = store[name], rawget(profile.packs, name)
    local item = memory and memory.pending and memory.pending[index]
    if item and type(pack) == "table" then
        Edits.Resolve(pack.lists, item, mine)
        pack.profile = Profile(pack.lists)
        table.remove(memory.pending, index)
    end
end

-- The priority `name` as generated: the player's edits go, pending ones too.
function ns.Discard(profile, store, name)
    local memory, pack = store[name], rawget(profile.packs, name)
    if memory and memory.baseline and type(pack) == "table" then
        pack.lists = Copy(memory.baseline)
        pack.profile = Profile(pack.lists)
        memory.pending = {}
    end
end

-- The player has seen the reports.
function ns.Seen(store)
    for _, memory in pairs(store) do
        memory.report = nil
    end
end

-- In the game ---------------------------------------------------------------

-- Hekili's profile, what the addon remembers for it, the player's class and
-- the specs Hekili has for it; nothing before Hekili is ready.
function ns.Context()
    local profile = Hekili.DB and Hekili.DB.profile
    if not profile or not profile.packs or not Hekili.Class then
        return
    end
    TiboHekiliPacksDB = TiboHekiliPacksDB or {}
    local key = Hekili.DB:GetCurrentProfile()
    TiboHekiliPacksDB[key] = TiboHekiliPacksDB[key] or {}
    local _, class = UnitClass("player")
    return profile, TiboHekiliPacksDB[key], class, Hekili.Class.specs or {}
end

-- After a priority's lists changed: as Hekili's own import button does.
function ns.Reload()
    Hekili:LoadScripts()
    Hekili:EmbedPackOptions()
end

local function Run()
    local profile, store, class, specs = ns.Context()
    if not profile then
        return
    end
    local rebuilt, news = ns.Sync(profile, store, class, specs)
    if rebuilt > 0 then
        ns.Reload()
    end
    if news then
        ns.Notify() -- UI.lua
    end
end

hooksecurefunc(Hekili, "RestoreDefaults", Run)
local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:SetScript("OnEvent", Run)
