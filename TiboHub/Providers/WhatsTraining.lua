-- TiboHub: What's Training?'s recipe sources (WhatsTraining_RecipeSources,
-- load-on-demand data for the WhatsTraining addon) as a provider of Crafting
-- (Crafting.lua), RecipeSources only, below SkillUp Forever (priority -1):
-- Crafting.RecipeSources asks it for a recipe SkillUp has no answer for.
-- No API, no version: its data is one global, read while it has the shape
-- expected and never written into:
--   WhatsTraining_RecipeSourcesData = {
--     sources = { [index] = { kind ("npc", "object", "item", "container"),
--       id, name (English), side ("Alliance", "Horde" or nil),
--       places = { { area, map, pins or cells } } } },
--     recipes = { [recipe spell ID] = { trainers, vendors (source indexes),
--       drops = { { category ("world", "zone", "boss", "specific",
--         "object", "container"), levels, area, method ("fishing",
--         "pickpocket"), instance, sources (source indexes) } },
--       quests = { { name, level, alternatives = { { id, areas,
--         sides ({ "Alliance" } or nil), starts, ends } } } } } } }
--   WhatsTraining_RecipeSourcesNames = { npc = { [id] = name }, object,
--     quest }: the client's language, set by its Names files (nil on an
--     English client)
-- Its answer, in SkillUp's shape: vendors and drops only from NPC sources
-- (an object, item or container source has no NPC to name; a pickpocketed
-- NPC counts as a drop), every quest alternative with an ID, world for a
-- world drop; itemID and a drop's chance it doesn't have. Names in the
-- client's language from WhatsTraining_RecipeSourcesNames, read when
-- answering (WhatsTraining also writes them into the data once it loads it:
-- either order gives the same), else the data's English. Nil and "none"
-- for a recipe it has no pattern source for (none, or only trainers).
-- Load-on-demand: the data is there once something loads it. WhatsTraining
-- loads it when it first needs it; this provider does too, when first asked,
-- with the calls WhatsTraining's Crafting/RecipeSources/Loader.lua makes
-- (C_AddOns.IsAddOnLoadable for this character, C_AddOns.LoadAddOn), only
-- while WhatsTraining itself is loaded (the data's Dependencies) and out of
-- combat (nil and "loading" meanwhile); a load that gives no data is not
-- tried again. Nothing at TiboHub's load. While loadable and not loaded, Api
-- answers an empty table, so the registry asks it and it can load.
-- Read in WhatsTraining_RecipeSources 12.1.1 and WhatsTraining (MIT): its
-- data is read at run time, nothing copied. Its toc loads the data from
-- "[Game]\Sources.xml", Camelot on this client by WhatsTraining's own toc
-- (its game type "camelot"): not tested in game, nor is anything here.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local ADDON, PARENT = "WhatsTraining_RecipeSources", "WhatsTraining"
local W = { key = ADDON, name = "What's Training? - Recipe Sources", priority = -1 }

local failed -- a load that gave no data: not tried again
local LOADABLE = {}

-- The data once loaded, while it has the shape expected; else nil.
local function Loaded()
    local data = WhatsTraining_RecipeSourcesData
    if type(data) == "table" and type(data.recipes) == "table" and type(data.sources) == "table" then return data end
    return nil
end

-- Whether this provider may load the data: WhatsTraining loaded, the data's
-- addon loadable on demand for this character.
local function Loadable()
    local A = C_AddOns
    if failed or not (A and A.IsAddOnLoaded and A.IsAddOnLoadable and A.LoadAddOn) then return false end
    if not A.IsAddOnLoaded(PARENT) then return false end
    local ok, loadable = pcall(A.IsAddOnLoadable, ADDON, UnitGUID and UnitGUID("player"), true)
    return ok and loadable and true or false
end

function W.Api()
    return Loaded() or Loadable() and LOADABLE or nil
end

-- The data, loading it if it may; nil, and "loading" while in combat.
local function Data()
    local data = Loaded()
    if data then return data end
    if not Loadable() then return nil end
    if InCombatLockdown and InCombatLockdown() then return nil, "loading" end
    pcall(C_AddOns.LoadAddOn, ADDON)
    data = Loaded()
    failed = data == nil
    return data
end

-- The name of source `id` of kind `kind` in the client's language, else `english`.
local function Name(kind, id, english)
    local names = WhatsTraining_RecipeSourcesNames
    local localized = type(names) == "table" and type(names[kind]) == "table" and names[kind][id]
    if type(localized) == "string" then return localized end
    return english
end

-- The zone of source `source`'s first place, by the game's name for its area; nil when unknown.
local function Zone(source)
    local place = type(source.places) == "table" and source.places[1]
    local area = type(place) == "table" and place.area
    if not (area and C_Map and C_Map.GetAreaInfo) then return nil end
    local ok, name = pcall(C_Map.GetAreaInfo, area)
    return ok and type(name) == "string" and name or nil
end

-- Whether the player's faction may use what `side` allows: a faction's name,
-- a list of them, or nil for both.
local function Usable(side)
    if side == nil then return true end
    local mine = UnitFactionGroup and UnitFactionGroup("player")
    if type(side) ~= "table" then return side == mine end
    if #side == 0 then return true end
    for _, s in ipairs(side) do
        if s == mine then return true end
    end
    return false
end

-- Source `index` of `data` as { npcID, name, zone, usable }: an NPC with a name, else nil.
local function Npc(data, index)
    local source = data.sources[index]
    if type(source) ~= "table" or source.kind ~= "npc" or type(source.id) ~= "number" then return nil end
    local name = Name("npc", source.id, source.name)
    if type(name) ~= "string" then return nil end
    return { npcID = source.id, name = name, zone = Zone(source), usable = Usable(source.side) }
end

local function List(t) return type(t) == "table" and t or {} end

function W.RecipeSources(recipeID)
    local data, why = Data()
    if not data then return nil, why or "none" end
    local row = data.recipes[recipeID]
    if type(row) ~= "table" then return nil, "none" end
    local out = { vendors = {}, quests = {}, drops = {}, world = false }
    for _, index in ipairs(List(row.vendors)) do
        out.vendors[#out.vendors + 1] = Npc(data, index)
    end
    for _, quest in ipairs(List(row.quests)) do
        for _, alt in ipairs(type(quest) == "table" and List(quest.alternatives) or {}) do
            local title = type(alt) == "table" and type(alt.id) == "number" and Name("quest", alt.id, quest.name)
            if type(title) == "string" then
                out.quests[#out.quests + 1] = { questID = alt.id, title = title, usable = Usable(alt.sides) }
            end
        end
    end
    for _, drop in ipairs(List(row.drops)) do
        if type(drop) == "table" then
            if drop.category == "world" then out.world = true end
            for _, index in ipairs(List(drop.sources)) do
                out.drops[#out.drops + 1] = Npc(data, index)
            end
        end
    end
    if not (out.world or out.vendors[1] or out.quests[1] or out.drops[1]) then return nil, "none" end
    return out
end

Hub.Registry.Add("crafting", W)
