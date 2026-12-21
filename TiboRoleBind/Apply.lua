-- Resolves roles to actions and applies them as override bindings; keeps
-- the rows the last apply bound (ns.BoundRows), for the rotation helper,
-- whether its target admitted `npcFirst` spells (ns.NpcFirstChanged), and
-- the talent tree read from the game (until ns.ForgetTalentTabs).
-- License: GPL-3.0-or-later.
local _, ns = ...

-- Owner of every override binding; ClearOverrideBindings(owner) restores
-- the player's own bindings untouched.
local owner = CreateFrame("Frame", "TiboRoleBindOwner", UIParent)
local macroButtons = {}

local function SpellName(id)
    local info = C_Spell.GetSpellInfo(id)
    return info and info.name
end
ns.SpellName = SpellName

-- The spellbook also lists spells learned at a later level, as greyed
-- "future" entries (Enum.SpellBookItemType: 1 Spell, 2 FutureSpell, the
-- order LibRangeCheck-3.0 in Hekili's Forever build maps). Returns the
-- entry's type, true when the type cannot be read, nil without an entry.
local FUTURE_SPELL = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.FutureSpell or 2
local function BookEntry(spell)
    if not C_SpellBook.FindSpellBookSlotForSpell then
        return nil
    end
    local ok, slot, bank = pcall(C_SpellBook.FindSpellBookSlotForSpell, spell, true)
    if not ok or not slot then
        return nil
    end
    local info = C_SpellBook.GetSpellBookItemInfo and select(2, pcall(C_SpellBook.GetSpellBookItemInfo, slot, bank))
    return type(info) == "table" and info.itemType or true
end

-- What each check says about a spell, for /trb check.
function ns.KnownSources(id)
    local name = SpellName(id)
    local ok, known = pcall(C_SpellBook.IsSpellKnown or error, id)
    return ("book %s | IsSpellKnown %s | book by name %s | by name %s"):format(tostring(BookEntry(id)),
        tostring(ok and known), tostring(name and BookEntry(name)), tostring(name and C_Spell.GetSpellInfo(name) ~= nil))
end

-- Talent spells of every class: they come with points, not with a level.
local talents
local function IsTalent(id)
    if not talents then
        talents = {}
        for _, data in pairs(TiboRoleBindClassData or {}) do
            for _, spell in pairs(data.spells or {}) do
                if spell.talent then
                    talents[spell.id] = true
                end
            end
        end
    end
    return talents[id]
end

local function IsKnown(id)
    -- Seen in game (hunter 10): four aspects of levels 20 to 46 passed the
    -- checks below. A trainer spell the game teaches at a higher level
    -- cannot be known yet.
    local level = not IsTalent(id) and C_Spell.GetSpellLevelLearned and C_Spell.GetSpellLevelLearned(id)
    local mine = UnitLevel("player")
    if type(level) == "number" and type(mine) == "number" and mine > 0 and level > mine then
        return false
    end
    -- FindSpellBookSlotForSpell is used by shipped Forever addons;
    -- IsSpellKnown is only documented, hence the pcall.
    local entry = BookEntry(id)
    if entry == FUTURE_SPELL then
        return false -- seen in game: a level 9 hunter was shown an aspect
    elseif entry then
        return true
    end
    if C_SpellBook.IsSpellKnown then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, id)
        if ok and known then
            return true
        end
    end
    -- Seen in game (rogue 34): a rank 1 ID stops counting as known once a
    -- higher rank is learned. A lookup by localized name only succeeds for
    -- spells in the spellbook (warcraft.wiki.gg, API types/SpellIdentifier),
    -- whatever the rank.
    local name = SpellName(id)
    if name == nil or BookEntry(name) == FUTURE_SPELL then
        return false
    end
    return C_Spell.GetSpellInfo(name) ~= nil
end
ns.IsKnown = IsKnown

local function ActiveMouse()
    return ns.MICE[TiboRoleBindDB.mouse]
end

local function MouseButton(id)
    local mouse = ActiveMouse()
    for _, button in ipairs(mouse and mouse.buttons or {}) do
        if button.id == id then
            return button
        end
    end
end

-- The WoW key a template entry (or slot) ends up on, or nil when the active
-- mouse has no such button.
function ns.ResolvedKey(entry)
    if entry.key then
        return entry.key
    end
    local button = MouseButton(entry.mouse)
    return button and button.key and ((entry.mod or "") .. button.key)
end

-- Position of a stance or form on the player's shapeshift bar, or nil when
-- the character does not have it. `form` is a spell key or a list of keys
-- (e.g. Dire Bear Form replaces Bear Form in the same slot).
local function FormIndex(data, form)
    local wanted = {}
    for _, key in ipairs(type(form) == "table" and form or { form }) do
        local name = SpellName(data.spells[key].id)
        if name then
            wanted[name] = true
        end
    end
    for index = 1, GetNumShapeshiftForms() do
        local _, _, _, spellID = GetShapeshiftFormInfo(index)
        local name = spellID and SpellName(spellID)
        if name and wanted[name] then
            return index
        end
    end
end

-- Equipment some spells need. Slots 16 / 17 are main hand / off hand; item
-- class 2 subclass 15 is a dagger (warcraft.wiki.gg, ItemType).
local GEAR = {
    dagger = function()
        local item = GetInventoryItemID("player", 16)
        if not item then
            return false
        end
        local _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(item)
        return classID == 2 and subClassID == 15
    end,
    shield = function()
        local item = GetInventoryItemID("player", 17)
        if not item then
            return false
        end
        local _, _, _, equipLoc = C_Item.GetItemInfoInstant(item)
        return equipLoc == "INVTYPE_SHIELD"
    end,
}

-- What the character is wearing: true, false, or nil when it cannot be read.
function ns.DetectGear(kind)
    local ok, has = pcall(GEAR[kind])
    if ok then
        return has
    end
end

-- The per-character setting (TiboRoleBindCharDB.gear[kind] = true / false) wins
-- over detection. When neither is available nothing is filtered out.
function ns.HasGear(kind)
    local forced = TiboRoleBindCharDB.gear[kind]
    if forced ~= nil then
        return forced
    end
    return ns.DetectGear(kind) ~= false
end

-- `value` when it is a `kind` and not one of the client's secret values.
local function Plain(value, kind)
    if type(value) == kind and not (issecretvalue and issecretvalue(value)) then
        return value
    end
end

-- The points spent in each talent tab and the tabs' names, in the tabs'
-- order, or nil. Seen in game (/trb check, 2026-11-26): the client has one
-- specialization per class ("Rogue", 0 points), so C_SpecializationInfo
-- cannot tell the trees apart, and the talents are one C_Traits tree for the
-- whole class (54 nodes on that rogue). That tree is split into one group
-- per tab, ordered by orderIndex, and a node's rank counts in the first of
-- its groups that is a tab: seen in game on a rogue (2026-12-10,
-- TiboHekiliPacks/Dump.lua's talents: the right tabs and ranks). Not tested
-- in game: another class. Raises on what it cannot read, since a node it
-- cannot read would make the sums wrong.
local function TabPoints()
    local traits, classTalents, specs = C_Traits, C_ClassTalents, C_SpecializationInfo
    local config = type(classTalents) == "table" and type(classTalents.GetActiveConfigID) == "function"
        and Plain(classTalents.GetActiveConfigID(), "number")
    if not config and type(specs) == "table" and type(specs.GetActiveSpecGroup) == "function"
        and type(specs.GetCombatConfigIDForSpecGroup) == "function" then
        local group = Plain(specs.GetActiveSpecGroup(), "number")
        config = group and Plain(specs.GetCombatConfigIDForSpecGroup(group), "number")
    end
    local info = config and traits.GetConfigInfo(config)
    local tree = type(info) == "table" and type(info.treeIDs) == "table" and Plain(info.treeIDs[1], "number")
    local groups = tree and traits.GetGroupDisplayInfoByTreeID(tree)
    local nodes = tree and traits.GetTreeNodes(tree)
    if type(groups) ~= "table" or type(nodes) ~= "table" then
        return nil
    end
    local tabs, byGroup = {}, {}
    for _, group in ipairs(groups) do
        local id = Plain(group.groupID, "number")
        if id then
            local tab = { order = Plain(group.orderIndex, "number") or #tabs, points = 0,
                name = Plain(group.displayName, "string") }
            tabs[#tabs + 1], byGroup[id] = tab, tab
        end
    end
    table.sort(tabs, function(a, b) return a.order < b.order end)
    for _, id in ipairs(nodes) do
        local node = traits.GetNodeInfo(config, id)
        if type(node) ~= "table" then
            return nil
        end
        if node.isVisible ~= false and type(node.groupIDs) == "table" then
            for _, group in ipairs(node.groupIDs) do
                local tab = byGroup[Plain(group, "number") or false]
                if tab then
                    local rank = node.activeRank or node.currentRank or node.ranksPurchased or 0
                    tab.points = tab.points + assert(Plain(rank, "number"), "rank")
                    break
                end
            end
        end
    end
    local points, names = {}, {}
    for index, tab in ipairs(tabs) do
        points[index], names[index] = tab.points, tab.name or "?"
    end
    return points, names
end

-- "name points, ..." per tab, or why not, for /trb check.
function ns.TabPointsText()
    local ok, points, names = pcall(TabPoints)
    if not ok or not points then
        return "none: " .. tostring(points)
    end
    local parts = {}
    for index, spent in ipairs(points) do
        parts[index] = names[index] .. " " .. spent
    end
    return table.concat(parts, ", ")
end

-- The tab with the most points, or false: no points, a tie for the most, or
-- not one tab per tree of ClassData `specs` (all nine are in the classic
-- tabs' order; that orderIndex gives that order is seen on a rogue only).
-- Kept until ns.ForgetTalentTabs (Core.lua, on every spell or talent event
-- and on entering the world): ns.Spec() asks it for every candidate.
local gameSpec
local function GameSpec(count)
    if gameSpec == nil then
        local ok, points = pcall(TabPoints)
        gameSpec = false
        if ok and type(points) == "table" and #points == count then
            local best, most, tie = nil, 0, false
            for index, spent in ipairs(points) do
                if spent > most then
                    best, most, tie = index, spent, false
                elseif spent == most and most > 0 then
                    tie = true
                end
            end
            gameSpec = not tie and best or false
        end
    end
    return gameSpec
end

function ns.ForgetTalentTabs()
    gameSpec = nil
end

-- The talent tree (1..3) of the character, or nil when it cannot be told.
-- A rotation helper installed and switched on answers first, through
-- ns.SpecProvider (Recommendations.lua); without its answer, the tab with the
-- most points (GameSpec). Without either the tree is chosen by hand in the
-- Roles tab.
function ns.DetectSpec()
    local _, class = UnitClass("player")
    local specs = (TiboRoleBindClassData[class] or {}).specs
    if not specs then
        return nil
    end
    local key = ns.HelperState() == "on" and ns.SpecProvider.CurrentSpecKey()
    if key then
        for index in ipairs(specs) do
            if ns.SpecKey(index) == key then
                return index
            end
        end
    end
    return GameSpec(#specs) or nil
end

-- The key of a tree of this class, as the spec provider takes it: the
-- English name of ClassData `specs` in lowercase, "_" for spaces
-- ("beast_mastery").
function ns.SpecKey(spec)
    local _, class = UnitClass("player")
    local data = TiboRoleBindClassData[class]
    local name = data and data.specs and data.specs[spec]
    return name and (name:lower():gsub(" ", "_")) or nil
end

-- The tree candidates with `spec` are checked against: the per-character
-- setting (TiboRoleBindCharDB.spec = 1..3) wins over detection. When it is not
-- known those candidates are skipped, so the table behaves as without them.
function ns.Spec()
    return TiboRoleBindCharDB.spec or ns.DetectSpec()
end

-- The display name of a tree of this class (ClassData `specs`).
function ns.SpecName(spec)
    local _, class = UnitClass("player")
    local data = TiboRoleBindClassData[class]
    local name = data and data.specs and data.specs[spec]
    return name and ns.L[name] or tostring(spec)
end

-- The tree a role's known candidate is waiting for, when the character's
-- tree is another one or not known: why the role can be empty.
function ns.NeedsSpec(role)
    local _, class = UnitClass("player")
    local data = TiboRoleBindClassData[class]
    for _, candidate in ipairs(data and data.roles[role] or {}) do
        if type(candidate) == "table" and candidate.spec and ns.Spec() ~= candidate.spec
            and ns.IsKnown(data.spells[candidate.spell].id) then
            return candidate.spec
        end
    end
end

-- A pet ability (warlock demons): known when the pet's spellbook has it.
-- Blizzard's API documentation for 1.60.1 has the second argument as the
-- spell bank, Enum.SpellBookSpellBank.Pet = 1 (docs/research-phase8.md, part 7).
local function IsPetSpellKnown(id)
    if C_SpellBook.IsSpellKnown then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, id, 1) -- 1 = pet bank
        return ok and known or false
    end
    return false
end

-- The localized names of the known spells in `keys` (one key or a list).
local function KnownNames(data, keys)
    local names = {}
    for _, key in ipairs(type(keys) == "table" and keys or { keys }) do
        local id = data.spells[key].id
        local name = SpellName(id)
        if name and IsKnown(id) then
            names[#names + 1] = name
        end
    end
    return names
end

-- Whether the target admits a spell meant for an enemy NPC (`npcFirst`): a
-- live target you can attack that is neither a player nor controlled by
-- one (a pet, a mind-controlled NPC). No macro condition tells a player from
-- an NPC, so the plan reads the target itself. False when a call is missing
-- or fails. Not tested in game.
-- The creature type is not read: seen in game (2026-12-14), a Pick Pocket
-- refused on a beast ("No pockets to pick") left the Ambush after it to go
-- off. TODO: not seen on a target already picked.
local function TargetIsEnemyNPC()
    if not (UnitExists and UnitCanAttack and UnitIsDead and UnitIsPlayer and UnitPlayerControlled) then
        return false
    end
    local ok, admits = pcall(function()
        return UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target")
            and not UnitIsPlayer("target") and not UnitPlayerControlled("target")
    end)
    return ok and admits and true or false
end

-- The localized name of the first `npcFirst` spell the class table names,
-- or nil when it names none (the General tab shows the setting only then).
function ns.NpcFirstSpell()
    local _, class = UnitClass("player")
    local data = TiboRoleBindClassData[class]
    for _, role in ipairs(ns.ROLES) do
        for _, candidate in ipairs(data and data.roles[role] or {}) do
            local keys = type(candidate) == "table" and candidate.npcFirst
            if keys then
                return SpellName(data.spells[type(keys) == "table" and keys[1] or keys].id)
            end
        end
    end
end

-- What the keys' `npcFirst` lines depend on right now: nil when the class
-- names no such spell or the setting is off, else whether the target admits
-- them. The keys are built from this answer (ns.NpcFirstChanged).
function ns.NpcFirstState()
    if not ns.opt.npcFirst or not ns.NpcFirstSpell() then
        return nil
    end
    return TargetIsEnemyNPC()
end

-- Returns { kind = "spell"|"item"|"macro", id, name, clauses, ... } or nil.
-- A class spell action always has `clauses`: a list of
-- { id, name, cond, target, ... }, the unconditional one (if any) last. Each
-- clause carries the macro options of its candidate (see ClassData/Rogue.lua).
-- An offensive racial is a long cooldown: only with a live enemy target,
-- like the class cooldowns. `home` is the role the racial belongs to.
local function RacialAction(id, name, home)
    local cond = home == "cd_offensive" and "harm,nodead" or nil
    return { kind = "spell", id = id, name = name, clauses = { { id = id, name = name, cond = cond } } }
end

local function ResolveOwn(role)
    -- A macro written by the player replaces everything generated for the role.
    local macro = TiboRoleBindCharDB.macros[role]
    if macro then
        return { kind = "macro", text = macro, name = "custom macro" }
    end

    local override = TiboRoleBindCharDB.overrides[role]
    if override then
        local kind, id = override:match("^(%a+):(%d+)$")
        id = tonumber(id)
        if kind == "item" then
            return { kind = "item", id = id, name = override }
        end
        local name = SpellName(id)
        if name and IsKnown(id) then
            return { kind = "spell", id = id, name = name }
        end
        return nil
    end

    local _, class = UnitClass("player")
    local data = TiboRoleBindClassData[class]
    local keyCommand = ns.KEY_COMMANDS[role]
    if keyCommand then
        -- Bound straight to the game's command (ApplyBindings), not cast.
        return { kind = "macro", text = "", command = keyCommand.command, name = keyCommand.name,
            label = keyCommand.name, icon = keyCommand.icon }
    end
    local command = ns.PET_COMMANDS[role]
    if command then
        -- `label` tells a generated command from the player's own macro.
        return data and data.petAttack
            and { kind = "macro", text = command.text, name = command.name, label = command.name, icon = _G[command.icon] } or nil
    end
    local candidates = data and data.roles[role]
    -- Without the shapeshift API every candidate counts as formless.
    local hasForms = GetNumShapeshiftForms and GetShapeshiftFormInfo
    local clauses, usedCond = {}, {}
    local npcTarget -- ns.NpcFirstState(), read once for the role
    for _, candidate in ipairs(candidates or {}) do
        local options = type(candidate) == "table" and candidate or { spell = candidate }
        local id = data.spells[options.spell].id
        local name = SpellName(id)
        local known = name and (options.pet and IsPetSpellKnown(id) or not options.pet and IsKnown(id))
        if known and (not options.gear or ns.HasGear(options.gear))
            and (not options.spec or ns.Spec() == options.spec)
            -- `solo`: the key a chained spell gets when chaining is off.
            and (not options.solo or ns.opt.noChain) then
            -- Conditions that decide when this candidate is the one cast.
            local form = hasForms and options.form
            local index = form and FormIndex(data, form)
            local conds = {}
            if index then
                conds[#conds + 1] = "stance:" .. index
            end
            if options.stealth then
                conds[#conds + 1] = "stealth"
            end
            if options.cond then
                conds[#conds + 1] = options.cond -- e.g. "combat", "nocombat"
            end
            local cond = #conds > 0 and table.concat(conds, ",") or nil
            -- A form the character does not have is skipped; the first known
            -- candidate per condition wins; one without conditions ends it.
            if (index or not form) and not usedCond[cond or ""] then
                usedCond[cond or ""] = true
                if options.npcFirst and npcTarget == nil then
                    npcTarget = ns.NpcFirstState() or false
                end
                local clause = {
                    id = id, name = name, cond = cond, target = options.target,
                    mouseover = options.mouseover, toggle = options.toggle,
                    stopcasting = options.stopcasting, stopattack = options.stopattack,
                    cancelform = options.cancelform, attack = options.attack,
                    first = not ns.opt.noChain and options.first and KnownNames(data, options.first) or nil,
                    -- Whatever chaining says: a setting of its own.
                    npcFirst = options.npcFirst and npcTarget and KnownNames(data, options.npcFirst) or nil,
                    npcFirstCond = options.npcFirstCond,
                    sequence = options.sequence and KnownNames(data, options.sequence) or nil,
                    reset = options.reset,
                }
                if options.channel then
                    -- Not while already channelling it: no restart on a mash.
                    clause.guard = "nochanneling:" .. name
                end
                clauses[#clauses + 1] = clause
                if not cond then
                    break
                end
            end
        end
    end
    local first = clauses[1]
    if not first then
        -- A role the class never fills: the character's racial for it. One
        -- the class fills later would push the racial to another key the
        -- day that spell is learned (MovedRacials places it for good).
        for _, id in ipairs(not ns.ClassFills(role) and ns.RACIALS[role] or {}) do
            local name = SpellName(id)
            if name and IsKnown(id) then
                return RacialAction(id, name, role)
            end
        end
        return nil
    end
    local names = {}
    for index, clause in ipairs(clauses) do
        names[index] = clause.name
    end
    return { kind = "spell", id = first.id, name = table.concat(names, " / "), clauses = clauses }
end

-- Whether the class has any spell for the role, learned or not: a role it
-- fills is no lasting place for a racial.
function ns.ClassFills(role)
    local _, class = UnitClass("player")
    local data = TiboRoleBindClassData[class]
    local candidates = data and data.roles[role]
    return candidates ~= nil and #candidates > 0
end

-- A racial whose own role the class fills goes to a role with a key that
-- the class never fills, so learning a spell never moves it (asked by the
-- player after Adrenaline Rush pushed Blood Fury off a key). Only when there
-- is no such role (the warrior fills them all) does it take one that is
-- merely empty today.
-- It looks first among roles of its own kind, most reachable key first (a
-- design choice), then the free slots, then the other kinds. A utility
-- racial (Cannibalize, Shadowmeld...) stops at the free slots: it would be a
-- waste of a combat key. Potion and mount are never used: those keys are for
-- items and travel.
local KINDS = {
    reaction = { "interrupt", "stun_main", "cc_quick", "defensive_minor", "panic", "defensive_major", "mobility", "cc_long" },
    rotation = { "cd_offensive", "aoe", "dot", "maintain_buff", "opener", "finisher", "builder" },
    utility  = { "utility", "self_heal_ooc" },
    -- Only the unmodified free slots: a racial must not land on Shift.
    extra    = { "extra_1", "extra_2", "extra_3", "extra_4", "extra_5", "extra_6", "extra_7", "extra_8" },
}
local SEARCH = {
    reaction = { "reaction", "extra", "utility", "rotation" },
    rotation = { "rotation", "extra", "reaction", "utility" },
    utility  = { "utility", "extra" },
}
local ALL_KINDS = {
    reaction = SEARCH.reaction,
    rotation = SEARCH.rotation,
    utility  = { "utility", "extra", "reaction", "rotation" },
}
local KIND_OF = {}
for kind, roles in pairs(KINDS) do
    for _, role in ipairs(roles) do
        KIND_OF[role] = kind
    end
end

-- Whether the template gives the role a key on the active devices.
local function HasKey(role)
    for _, entry in ipairs(ns.Template()) do
        if entry.role == role then
            local button = entry.mouse and MouseButton(entry.mouse)
            if entry.key or (button and button.key) then
                return true
            end
        end
    end
    return false
end

-- role -> { id, name, home } for every racial that had to move. Home roles
-- are walked in the fixed order of ns.ROLES so the result never depends on
-- table order.
local function MovedRacials()
    local moved = {}
    for _, home in ipairs(ns.ROLES) do
        for _, id in ipairs(ns.RACIALS[home] or {}) do
            local name = SpellName(id)
            if name and IsKnown(id) then
                -- Already on a key: in its own role, or chosen by hand.
                local placed = false
                for _, role in ipairs(ns.ROLES) do
                    local own = ResolveOwn(role)
                    placed = placed or (own ~= nil and own.id == id)
                end
                for _, lasting in ipairs({ true, false }) do
                    -- A lasting place may be a combat key even for a utility
                    -- racial: better than one that changes later.
                    for _, kind in ipairs(lasting and ALL_KINDS[KIND_OF[home]] or SEARCH[KIND_OF[home]]) do
                        for _, role in ipairs(KINDS[kind]) do
                            if not placed and not moved[role] and HasKey(role) and not ResolveOwn(role)
                                and not (lasting and ns.ClassFills(role)) then
                                moved[role] = { id = id, name = name, home = home }
                                placed = true
                            end
                        end
                    end
                end
            end
        end
    end
    return moved
end

-- `memo`, given by ns.Plan only, keeps MovedRacials' answer for the rest of
-- that plan. Each call still gets its own action: the plan writes a key's
-- target and rank into it, and a role can have two keys.
local function ResolveBase(role, memo)
    local own = ResolveOwn(role)
    if own then
        return own
    end
    local moved = memo and memo.moved or MovedRacials()
    if memo then
        memo.moved = moved
    end
    local spot = moved[role]
    if not spot then
        return nil
    end
    local action = RacialAction(spot.id, spot.name, spot.home)
    action.moved = role ~= spot.home
    return action
end

-- Roles whose macro first picks an enemy and starts auto-attack.
local ATTACK_ROLES = { builder = true, finisher = true, dot = true }

local function ResolveRole(role, memo)
    local action = ResolveBase(role, memo)
    if action and action.kind == "spell" then
        action.attack = ATTACK_ROLES[role] or false
        for _, clause in ipairs(action.clauses or {}) do
            action.attack = action.attack or clause.attack or false
        end
    end
    return action
end
ns.ResolveRole = ResolveRole

-- The highest rank the character knows of a spell, and the game's own words
-- for a rank ("Rank %d", "Rango %d"...), from the spell's subtext. A cast
-- by name is the highest rank (research-phase1); "Name(Rank 3)" casts rank
-- 3 in Forever (games.gg and wow-forever.gg macro guides, Blizzard forum
-- "Macro Auto Downrank Tag"). The subtext is what ForeverRank reads to tell
-- ranks apart. nil for a spell without ranks.
function ns.SpellRank(name)
    if not name or not C_Spell.GetSpellSubtext then
        return nil
    end
    local ok, subtext = pcall(C_Spell.GetSpellSubtext, name)
    local top = ok and type(subtext) == "string" and tonumber(subtext:match("(%d+)"))
    if not top then
        return nil
    end
    return top, (subtext:gsub("%d+", "%%d", 1))
end

-- The spell a key's rank applies to: the role's own spell (its first one
-- when several share the key), not a moved racial, an item or a macro.
function ns.RankedSpell(action)
    if not action or action.kind ~= "spell" or action.moved then
        return nil
    end
    return action.clauses and action.clauses[1] or action
end

-- Builds the full plan without touching any binding (safe in combat).
-- Each row: { entry, key, keyLabel, action }.
function ns.Plan()
    local rows = {}
    -- Local to this call, so an error cannot leave it to a later one.
    local memo = {}
    for _, entry in ipairs(ns.Template()) do
        local row = { entry = entry }
        if entry.mouse then
            local button = MouseButton(entry.mouse)
            local mod = entry.mod or ""
            row.key = button and button.key and (mod .. button.key)
            row.keyLabel = button and (button.label .. (row.key and (" = " .. row.key) or "")) or (mod .. entry.mouse)
        else
            row.key = entry.key
            row.keyLabel = entry.key
        end
        row.action = ResolveRole(entry.role, memo)
        -- A moved racial is not the role's spell: the entry's target (e.g.
        -- focus for the interrupt) does not apply to it.
        if row.action and entry.target and not row.action.moved then
            row.action.target = entry.target
            for _, clause in ipairs(row.action.clauses or {}) do
                clause.target = entry.target
            end
        end
        -- A lower rank chosen on the key; one at or above the highest known
        -- is the plain cast.
        local main = entry.rank and ns.RankedSpell(row.action)
        if main then
            local top, words = ns.SpellRank(main.name)
            if top and entry.rank < top then
                main.rankText = words:format(entry.rank)
                row.action.rank = entry.rank
            end
        end
        rows[#rows + 1] = row
    end
    return rows
end

-- "[a,b]" from the parts that are set; "" when there is none.
local function Bracket(...)
    local parts = {}
    for index = 1, select("#", ...) do
        local part = select(index, ...)
        if part and part ~= "" then
            parts[#parts + 1] = part
        end
    end
    return #parts > 0 and ("[" .. table.concat(parts, ",") .. "]") or ""
end

-- What a clause casts, as written in its macro line: the spell name, or for
-- a /castsequence clause the whole sequence ("reset=7 A, B"), which is also
-- the name the game keeps the sequence's progress under.
local function SpellText(clause)
    local name = (clause.toggle and "!" or "") .. clause.name .. (clause.rankText and ("(" .. clause.rankText .. ")") or "")
    if clause.sequence and #clause.sequence > 0 then
        name = (clause.reset and ("reset=" .. clause.reset .. " ") or "") .. name .. ", " .. table.concat(clause.sequence, ", ")
    end
    return name
end
ns.SpellText = SpellText

-- One clause of a /cast line: its conditions and the spell name.
local function ClauseText(clause)
    local name = SpellText(clause)
    local own = Bracket(clause.cond, clause.guard)
    local where
    if clause.target == "mouseover" then
        -- Only the unit under the cursor: with nobody there the key does nothing.
        where = Bracket("@mouseover,exists", clause.cond, clause.guard)
    elseif clause.target then
        where = Bracket("@" .. clause.target, clause.cond, clause.guard)
    elseif clause.mouseover == "harm" and ns.opt.mouseover then
        -- The enemy under the cursor when there is one, else the target.
        where = Bracket("@mouseover,harm,nodead", clause.cond, clause.guard) .. (own ~= "" and own or "[]")
    elseif clause.mouseover == "help" and ns.opt.mouseover then
        -- The friend under the cursor, else a friendly target, else yourself.
        where = Bracket("@mouseover,help,nodead", clause.cond, clause.guard)
            .. Bracket("help,nodead", clause.cond, clause.guard)
            .. Bracket("@player", clause.cond, clause.guard)
    elseif clause.mouseover == "help" then
        where = Bracket("help,nodead", clause.cond, clause.guard) .. Bracket("@player", clause.cond, clause.guard)
    elseif clause.mouseover == "any" then
        -- A spell that heals a friend and hurts an enemy: whoever is under the cursor, else the target, else yourself.
        where = (ns.opt.mouseover and Bracket("@mouseover,exists,nodead", clause.cond, clause.guard) or "")
            .. Bracket("exists,nodead", clause.cond, clause.guard)
            .. Bracket("@player", clause.cond, clause.guard)
    else
        where = own
    end
    return (where ~= "" and (where .. " ") or "") .. name
end

-- The spell a custom macro would cast right now: of its /cast and /use
-- lines, the first whose spell is usable, else the first one. Used to pick
-- an icon and a cooldown for the macro.
function ns.MacroSpell(text)
    local first
    for line in text:gmatch("[^\n]+") do
        local command, arguments = line:match("^%s*/(%a+)%s+(.+)$")
        command = command and command:lower()
        if command == "cast" or command == "use" then
            local name = SecureCmdOptionParse(arguments)
            name = name and name:gsub("^!", "")
            if name and name ~= "" then
                first = first or name
                if C_Spell.IsSpellUsable(name) then
                    return name
                end
            end
        end
    end
    return first
end

-- The macro of an action. Line order follows the Forever macro guides
-- (docs/research-phase6.md): cut your own cast, stop or start attacking,
-- leave the form, then the spells; a spell for an enemy NPC target goes
-- before the attack lines (see below). Several /cast lines on one key: the game
-- casts the first that can be cast (and any that skips the global cooldown).
-- TODO (sources disagree): every command is documented on the wiki in
-- general; that they behave like this in Forever comes from guides. In
-- particular the wiki's "Making a macro" page says a failed cast blocks the
-- lines after it, while the guides rely on the next /cast going off; `first`
-- is only used where a guide does. Seen in game (2026-12-04): a Garrote
-- refused out of stealth did block the Ghostly Strike line after it, so that
-- pair is a `sequence` instead.
local function MacroText(action)
    if action.kind == "macro" then
        return action.text
    end
    if action.kind == "item" then
        return "/use item:" .. action.id
    end
    local clauses = action.clauses or { action }
    local _, class = UnitClass("player")
    local data = TiboRoleBindClassData[class] or {}
    local lines, flag = {}, {}
    for _, clause in ipairs(clauses) do
        flag.stopcasting = flag.stopcasting or clause.stopcasting
        flag.stopattack = flag.stopattack or clause.stopattack
    end

    if flag.stopcasting then
        lines[#lines + 1] = "/stopcasting"
    end
    if flag.stopattack then
        -- Crowd control that breaks on damage: stop swinging first.
        lines[#lines + 1] = "/stopattack"
    end
    -- Spells for an enemy NPC target, there only while the target is one
    -- (ResolveOwn): on the target, so not before a clause cast on another
    -- unit, and before /targetenemy, which could pick a player. `harm,nodead`
    -- keep the line quiet on a target that changed since, as the clause's
    -- and the line's own conditions (`npcFirstCond`) do where the spell
    -- cannot go: a refused cast can block the lines after it.
    for _, clause in ipairs(clauses) do
        if not clause.target and not clause.mouseover then
            for _, name in ipairs(clause.npcFirst or {}) do
                lines[#lines + 1] = "/cast " .. Bracket(clause.cond, clause.npcFirstCond, "harm,nodead") .. " " .. name
            end
        end
    end
    if not flag.stopattack and action.attack then
        -- No target, a friendly one or a dead one: take the nearest enemy.
        lines[#lines + 1] = "/targetenemy [noharm][dead]"
        if data.petAttack then
            lines[#lines + 1] = "/petattack [harm,nodead]"
        end
        if data.autoAttack then
            -- Not in stealth: a swing would break it before the opener.
            lines[#lines + 1] = "/startattack [nostealth]"
        end
    end

    local casts, sequence = {}, false
    for index, clause in ipairs(clauses) do
        sequence = sequence or (clause.sequence and #clause.sequence > 0)
        if clause.cancelform then
            -- Only when this clause is the one cast: not in a form that an
            -- earlier clause handles.
            local outside = {}
            for earlier = 1, index - 1 do
                local stance = (clauses[earlier].cond or ""):match("stance:(%d+)")
                if stance then
                    outside[#outside + 1] = "nostance:" .. stance
                end
            end
            lines[#lines + 1] = "/cancelform" .. (#outside > 0 and (" [" .. table.concat(outside, ",") .. "]") or "")
        end
        -- Spells to try before this one, under the same condition.
        for _, name in ipairs(clause.first or {}) do
            lines[#lines + 1] = "/cast " .. (clause.cond and ("[" .. clause.cond .. "] ") or "") .. name
        end
        casts[index] = ClauseText(clause)
    end
    -- /castsequence picks among "; " clauses like /cast does; a clause with
    -- one spell is a sequence of one.
    local cast = (sequence and "/castsequence " or "/cast ") .. table.concat(casts, "; ")
    lines[#lines + 1] = cast

    local text = table.concat(lines, "\n")
    if #text > 255 then
        return cast -- the game's limit: keep the cast, drop the extras
    end
    return text
end
ns.MacroText = MacroText

-- A secure button only fires when the click direction matches the
-- cast-on-key-down setting.
local function ClickMode()
    local getBool = C_CVar and C_CVar.GetCVarBool or GetCVarBool
    return getBool("ActionButtonUseKeyDown") and "AnyDown" or "AnyUp"
end

local function MacroButton(index, text)
    local button = macroButtons[index]
    if not button then
        button = CreateFrame("Button", "TiboRoleBindMacro" .. index, UIParent, "SecureActionButtonTemplate")
        button:SetAttribute("type", "macro")
        -- Tells the overlay the key was pressed, so it can flash its icon.
        button:SetScript("PostClick", function(self)
            if ns.FlashKey then
                ns.FlashKey(self.boundKey)
            end
        end)
        macroButtons[index] = button
    end
    button:SetAttribute("macrotext", text)
    button:RegisterForClicks(ClickMode())
    return button
end

-- Seen in game (player report, 2026-11-27): a modified key with no binding
-- of its own falls back to the plain key's, so Shift + a thumb button cast
-- that button's spell. At the player's request a key TiboRoleBind uses does only
-- what the overlay shows for it: every combination of it and the modifiers
-- that has nothing to cast is bound to a button that does nothing, also over
-- a game keybind of the player's own.
-- TODO: the order of the modifiers in a key name (ALT-CTRL-SHIFT-META-) has
-- META last from one source (another Forever addon).
local COMBOS = { "" }
for _, mod in ipairs({ "ALT-", "CTRL-", "SHIFT-", "META-" }) do
    for index = 1, #COMBOS do
        COMBOS[#COMBOS + 1] = COMBOS[index] .. mod
    end
end
-- One button for each key, so the overlay can flash the cell of an empty
-- key that was pressed (the player sees what they hit).
local idleButtons, idleCount = {}, 0
local function IdleButton(base)
    local button = idleButtons[base]
    if not button then
        idleCount = idleCount + 1
        button = CreateFrame("Button", "TiboRoleBindIdle" .. idleCount, UIParent)
        button:SetScript("OnClick", function()
            if ns.FlashKey then
                ns.FlashKey(base)
            end
        end)
        idleButtons[base] = button
    end
    button:RegisterForClicks(ClickMode())
    return button
end

-- The key names of the plan's keys that must do nothing: for each key of the
-- plan, the combinations with no action of their own. Also returns the set
-- of keys that have one.
-- A key name without its modifiers, and the modifiers.
function ns.BaseKey(key)
    local base, stripped = key
    repeat
        stripped = false
        for _, mod in ipairs({ "ALT-", "CTRL-", "SHIFT-", "META-" }) do
            if #base > #mod and base:sub(1, #mod) == mod then
                base, stripped = base:sub(#mod + 1), true
            end
        end
    until not stripped
    return base, key:sub(1, #key - #base)
end

function ns.IdleKeys(rows)
    local bound, bases, list = {}, {}, {}
    for _, row in ipairs(rows) do
        if row.key then
            bases[ns.BaseKey(row.key)] = true
            bound[row.key] = bound[row.key] or (row.action and true or nil)
        end
    end
    -- A mouse button that only sends a key because the mouse software was
    -- told to (`ghub`) is TiboRoleBind's even with no role on it: it does
    -- nothing, instead of whatever the game has on that key (F12, the bag).
    for _, def in ipairs((ns.MICE[TiboRoleBindDB.mouse] or {}).buttons or {}) do
        if def.ghub and def.key then
            bases[def.key] = true
        end
    end
    for base in pairs(bases) do
        for _, combo in ipairs(COMBOS) do
            if not bound[combo .. base] then
                list[#list + 1] = combo .. base
            end
        end
    end
    -- The plain key and the single modifiers first, the rarer combinations
    -- last: if the game rejects one of those names, the common ones are in.
    table.sort(list, function(a, b)
        local _, modsA = ns.BaseKey(a)
        local _, modsB = ns.BaseKey(b)
        if #modsA ~= #modsB then
            return #modsA < #modsB
        end
        return a < b
    end)
    return list, bound
end

-- The rows whose key casts something now (the last apply), for the rotation
-- helper's key text (Recommendations.lua): read whenever the helper wants,
-- in combat too, so a list kept here and not a new plan.
local boundRows = {}
function ns.BoundRows()
    return boundRows
end

-- ns.NpcFirstState() as the last apply read it.
local appliedNpcFirst = nil

-- True when the target no longer gives the answer the keys were built from
-- (ns.NpcFirstState): their `npcFirst` lines are out of date.
function ns.NpcFirstChanged()
    return ns.NpcFirstState() ~= appliedNpcFirst
end

-- Must only be called out of combat (Core guards this).
-- Returns the plan that was applied.
function ns.ApplyBindings()
    ClearOverrideBindings(owner)
    appliedNpcFirst = ns.NpcFirstState()
    local rows = ns.Plan()
    boundRows = {}
    -- "Keys with the overlay": hiding the overlay gives the keys back too.
    if not TiboRoleBindCharDB.enabled or (ns.opt.keysFollowHUD and not TiboRoleBindCharDB.hud.shown) then
        ns.HelperKeysChanged()
        return rows
    end
    for index, row in ipairs(rows) do
        local action = row.action
        if row.key and action and action.command then
            SetOverrideBinding(owner, false, row.key, action.command) -- the zoom
        elseif row.key and action then
            -- Every key clicks one of our buttons, even for a plain spell:
            -- the click is what lets the overlay know the key was pressed.
            local button = MacroButton(index, MacroText(action))
            button.boundKey = row.key
            SetOverrideBindingClick(owner, false, row.key, button:GetName(), "LeftButton")
            boundRows[#boundRows + 1] = row
        end
    end
    ns.HelperKeysChanged()
    if not ns.opt.keepEmptyKeys then
        -- One call at a time: a key name the game does not accept must not
        -- stop the rest. ns.idleStatus is for /trb check.
        local keys, rejected = ns.IdleKeys(rows), nil
        for _, key in ipairs(keys) do
            local ok = pcall(SetOverrideBindingClick, owner, false, key, IdleButton(ns.BaseKey(key)):GetName(), "LeftButton")
            rejected = rejected or (not ok and key) or nil
        end
        ns.idleStatus = ("%d keys bound to nothing, first rejected: %s"):format(#keys, rejected or "none")
    else
        ns.idleStatus = "off (Empty keys: left to the game)"
    end
    return rows
end
