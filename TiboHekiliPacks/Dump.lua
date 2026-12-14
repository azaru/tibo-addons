-- A dump of the logged-in character for an offline simulation: hekili-sim's
-- sim.py (outside this repository) reads it from the character's saved
-- variables to simulate the character in WoWSims. Written on entering the
-- world and on logout (which a /reload fires too, before the game writes saved
-- variables), replacing the last dump. Only the logout dump reaches the disk:
-- talents, gear or spells the game does not answer then are carried over from
-- the last dump that had them, else left out. It reads the game only, never
-- Hekili. Every game call is guarded.
-- TiboHekiliPacksCharDB.sim, per character (a contract with sim.py: raise
-- `version` when the shape changes, never rename a key):
--   version         1, the shape's
--   at              time() of the dump
--   partsAt         { talents, gear, spells = time() each was read }: older than `at` when carried over
--   name, realm     UnitName("player"), GetRealmName()
--   class, race     the English tokens: UnitClass's and UnitRace's second returns ("ROGUE", "Orc")
--   level           UnitLevel("player")
--   talents         one entry per talent tab, in the order the game shows the tabs:
--     name            the tab's name, as the client shows it
--     [i]             { tier, column, rank, name }: every talent of the tab, rank 0 too
--   gear            [inventory slot 1..18] = the item string of the slot's link, from "item:"
--                   up to the "|h"; an empty slot is absent
--   spells          { id, name }: every spell of the player's spellbook, passives too, not
--                   the pet's nor those not learned yet, in book order
-- Talents: Forever has no GetNumTalentTabs nor GetTalentInfo (LFGForever's
-- core/talents.lua, Hekili's Game/API/Facade.lua); a class has one C_Traits
-- tree (seen in game: TiboRoleBind/Apply.lua), split into one group per tab
-- (LFGForever's core/talents.lua).
-- There a talent's tier and column are counted from its node's place on a
-- grid, as ForeverDungeonJournal's Systems/CharacterSnapshot.lua does (a tab
-- with no talent in its first column would come out one column to the left),
-- and a tab's talents are in tier, then column order. A client with the
-- classic functions gets the game's tiers and columns, in GetTalentInfo order.
-- Seen in game (rogue, 2026-12-10): talents through C_Traits, with the right
-- tiers, columns and ranks in its three tabs; spells through C_SpellBook; gear
-- links on entering the world and on a /reload. On a real logout the gear
-- links answer nil for every slot, so the gear is carried over from the login
-- dump. Not seen: the classic talent and spellbook functions, another class.
-- License: GPL-3.0-or-later.
local addonName, ns = ...

local VERSION = 1
local GEAR_SLOTS = 18
local BOOK_SLOTS = 1024 -- a bound on the spellbook walk

-- `value` when it is a `kind` and not one of the client's secret values, else nil.
local function Plain(value, kind)
    if type(value) ~= kind or (issecretvalue and issecretvalue(value)) then
        return nil
    end
    return value
end

local function Answer(ok, ...)
    if ok then
        return ...
    end
end

-- What `fn(...)` returns; nothing when `fn` is not a function or raises.
local function Call(fn, ...)
    if type(fn) == "function" then
        return Answer(pcall(fn, ...))
    end
end

local function SpellName(id)
    local spell = type(C_Spell) == "table" and C_Spell or {}
    local name = Plain(Call(spell.GetSpellName, id), "string")
    if not name then
        local info = Call(spell.GetSpellInfo, id)
        name = type(info) == "table" and Plain(info.name, "string") or nil
    end
    return name
end

-- Talents ---------------------------------------------------------------------

-- The first of `node`'s fields `keys` that holds a number.
local function First(node, keys)
    for _, key in ipairs(keys) do
        local value = Plain(node[key], "number")
        if value then
            return value
        end
    end
end

-- The lowest of `nodes`' `key` (posX or posY), and the step of their grid: the
-- smallest gap between two of its values (nil with fewer than two values).
local function Grid(nodes, key)
    local values, seen = {}, {}
    for _, node in ipairs(nodes) do
        if not seen[node[key]] then
            seen[node[key]] = true
            values[#values + 1] = node[key]
        end
    end
    table.sort(values)
    local step
    for index = 2, #values do
        local gap = values[index] - values[index - 1]
        if gap > 0.5 and (not step or gap < step) then
            step = gap
        end
    end
    return values[1], step
end

-- The name of the talent on trait node `node` of build `config`.
local function NodeName(traits, config, node)
    local entry = type(node.activeEntry) == "table" and Plain(node.activeEntry.entryID, "number")
        or type(node.entryIDs) == "table" and Plain(node.entryIDs[1], "number")
    local entryInfo = entry and Call(traits.GetEntryInfo, config, entry)
    local definition = type(entryInfo) == "table" and Plain(entryInfo.definitionID, "number")
    local info = definition and Call(traits.GetDefinitionInfo, definition)
    if type(info) ~= "table" then
        return nil
    end
    local spell = Plain(info.spellID, "number") or Plain(info.overriddenSpellID, "number")
    return spell and SpellName(spell) or Plain(info.overrideName, "string")
end

-- The talents from the active build's C_Traits tree; nil without one.
local function TraitTalents()
    local traits, classTalents, specs = C_Traits, C_ClassTalents, C_SpecializationInfo
    if type(traits) ~= "table" then
        return nil
    end
    local config = type(classTalents) == "table" and Plain(Call(classTalents.GetActiveConfigID), "number")
    if not config and type(specs) == "table" then
        local group = Plain(Call(specs.GetActiveSpecGroup), "number")
        config = group and Plain(Call(specs.GetCombatConfigIDForSpecGroup, group), "number")
    end
    local info = config and Call(traits.GetConfigInfo, config)
    local tree = type(info) == "table" and type(info.treeIDs) == "table" and Plain(info.treeIDs[1], "number")
    local groups = tree and Call(traits.GetGroupDisplayInfoByTreeID, tree)
    local nodes = tree and Call(traits.GetTreeNodes, tree)
    if type(groups) ~= "table" or type(nodes) ~= "table" then
        return nil
    end
    local tabs, byGroup = {}, {}
    for _, group in ipairs(groups) do
        local id = type(group) == "table" and Plain(group.groupID, "number")
        if id then
            local tab = { name = Plain(group.displayName, "string"), order = Plain(group.orderIndex, "number") or #tabs,
                nodes = {} }
            tabs[#tabs + 1], byGroup[id] = tab, tab
        end
    end
    if #tabs == 0 then
        return nil
    end
    table.sort(tabs, function(a, b) return a.order < b.order end)
    for _, id in ipairs(nodes) do
        local node = Call(traits.GetNodeInfo, config, id)
        if type(node) == "table" and node.isVisible ~= false and Plain(node.posX, "number")
            and Plain(node.posY, "number") and type(node.groupIDs) == "table" then
            for _, group in ipairs(node.groupIDs) do
                local tab = byGroup[group]
                if tab then
                    tab.nodes[#tab.nodes + 1] = node
                    break
                end
            end
        end
    end
    -- Each tab's grid starts at its own first tier and column; the steps are
    -- the smallest of all tabs' (one tab may lack a tier or column another has).
    local width, height, count = nil, nil, 0
    for _, tab in ipairs(tabs) do
        local stepX, stepY
        tab.left, stepX = Grid(tab.nodes, "posX")
        tab.top, stepY = Grid(tab.nodes, "posY")
        width = stepX and math.min(stepX, width or stepX) or width
        height = stepY and math.min(stepY, height or stepY) or height
        count = count + #tab.nodes
    end
    if count == 0 then -- no node in any tab: nothing read, not a character without talents
        return nil
    end
    width, height = width or 1, height or 1
    local talents = {}
    for index, tab in ipairs(tabs) do
        local list = {}
        for _, node in ipairs(tab.nodes) do
            list[#list + 1] = {
                tier = math.floor((node.posY - tab.top) / height + 0.5) + 1,
                column = math.floor((node.posX - tab.left) / width + 0.5) + 1,
                rank = First(node, { "activeRank", "currentRank", "ranksPurchased" }) or 0,
                name = NodeName(traits, config, node),
            }
        end
        table.sort(list, function(a, b)
            if a.tier ~= b.tier then
                return a.tier < b.tier
            end
            return a.column < b.column
        end)
        list.name = tab.name
        talents[index] = list
    end
    return talents
end

-- The talents from the classic functions; nil without them.
local function ClassicTalents()
    local count = Plain(Call(GetNumTalentTabs), "number")
    if not count then
        return nil
    end
    local talents = {}
    for tab = 1, count do
        local first, second = Call(GetTalentTabInfo, tab)
        local list = { name = Plain(first, "string") or Plain(second, "string") }
        for index = 1, Plain(Call(GetNumTalents, tab), "number") or 0 do
            local name, _, tier, column, rank = Call(GetTalentInfo, tab, index)
            tier, column = Plain(tier, "number"), Plain(column, "number")
            if tier and column then
                list[#list + 1] = { tier = tier, column = column, rank = Plain(rank, "number") or 0,
                    name = Plain(name, "string") }
            end
        end
        talents[tab] = list
    end
    return talents
end

local function Talents()
    local ok, talents = pcall(TraitTalents)
    if ok and talents then
        return talents
    end
    return ClassicTalents()
end

-- Gear and spells -------------------------------------------------------------

local function Gear()
    if type(GetInventoryItemLink) ~= "function" then
        return nil
    end
    local gear = {}
    for slot = 1, GEAR_SLOTS do
        local link = Plain(Call(GetInventoryItemLink, "player", slot), "string")
        gear[slot] = link and link:match("item:[^|]+")
    end
    return next(gear) and gear or nil -- no link at all: nothing read (a real logout), not a character with nothing on
end

-- The player's book through C_SpellBook, walked to its first empty slot:
-- profession spells come after the slots its skill lines count (QuestieTrace's
-- Modules/Trackers/SpellBook.lua). Nil without C_SpellBook, or with an empty
-- book.
local function BookSpells()
    local book = C_SpellBook
    if type(book) ~= "table" or type(book.GetSpellBookItemType) ~= "function" then
        return nil
    end
    local enum = type(Enum) == "table" and Enum or {}
    local bank = enum.SpellBookSpellBank and enum.SpellBookSpellBank.Player or 0
    local learned = enum.SpellBookItemType and enum.SpellBookItemType.Spell or 1
    local spells, seen = {}, {}
    for slot = 1, BOOK_SLOTS do
        -- Not guarded: a slot that raises leaves the whole book out, not a book cut short.
        local kind, id = book.GetSpellBookItemType(slot, bank)
        kind, id = Plain(kind, "number"), Plain(id, "number")
        if not kind or kind == 0 then -- 0: Enum.SpellBookItemType.None
            break
        end
        if kind == learned and id and not seen[id] then
            seen[id] = true
            spells[#spells + 1] = { id = id,
                name = SpellName(id) or Plain(Call(book.GetSpellBookItemName, slot, bank), "string") }
        end
    end
    return #spells > 0 and spells or nil -- an empty book: not loaded yet
end

-- The player's book through the classic functions; nil without them.
local function ClassicSpells()
    local tabs = Plain(Call(GetNumSpellTabs), "number")
    if not tabs then
        return nil
    end
    local spells, seen = {}, {}
    for tab = 1, tabs do
        local _, _, offset, count = Call(GetSpellTabInfo, tab)
        offset, count = Plain(offset, "number"), Plain(count, "number")
        for slot = (offset or 0) + 1, (offset or 0) + (count or 0) do
            local kind, id = Call(GetSpellBookItemInfo, slot, "spell")
            id = Plain(id, "number")
            if kind == "SPELL" and id and not seen[id] then
                seen[id] = true
                spells[#spells + 1] = { id = id, name = Plain(Call(GetSpellBookItemName, slot, "spell"), "string") }
            end
        end
    end
    return spells
end

local function Spells()
    local ok, spells = pcall(BookSpells)
    if ok and spells then
        return spells
    end
    return ClassicSpells()
end

-- The dump -------------------------------------------------------------------

local PARTS = { talents = Talents, gear = Gear, spells = Spells }

-- The character as TiboHekiliPacksCharDB.sim holds it (the header's shape),
-- with the parts not read now taken from `old`, the last dump.
local function Dump(old)
    old = type(old) == "table" and old.version == VERSION and old or {}
    local oldAt = type(old.partsAt) == "table" and old.partsAt or {}
    local sim = {
        version = VERSION,
        at = Plain(Call(time), "number"),
        name = Plain(Call(UnitName, "player"), "string"),
        realm = Plain(Call(GetRealmName), "string"),
        class = Plain(select(2, Call(UnitClass, "player")), "string"),
        race = Plain(select(2, Call(UnitRace, "player")), "string"),
        level = Plain(Call(UnitLevel, "player"), "number"),
        partsAt = {},
    }
    for key, Read in pairs(PARTS) do
        local ok, value = pcall(Read)
        if ok and value ~= nil then
            sim[key], sim.partsAt[key] = value, sim.at
        elseif old[key] ~= nil then
            -- A dump from before partsAt read every part at its `at`.
            sim[key], sim.partsAt[key] = old[key], oldAt[key] or old.at
        end
    end
    return sim
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:SetScript("OnEvent", function()
    if type(TiboHekiliPacksCharDB) ~= "table" then
        TiboHekiliPacksCharDB = {}
    end
    local ok, sim = pcall(Dump, TiboHekiliPacksCharDB.sim)
    if ok then
        TiboHekiliPacksCharDB.sim = sim
    end
end)
