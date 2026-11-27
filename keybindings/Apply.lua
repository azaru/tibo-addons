-- Resolves roles to actions and applies them as override bindings.
-- License: GPL-3.0-or-later.
local _, ns = ...

-- Owner of every override binding; ClearOverrideBindings(owner) restores
-- the player's own bindings untouched.
local owner = CreateFrame("Frame", "RoleBindOwner", UIParent)
local macroButtons = {}

local function SpellName(id)
    local info = C_Spell.GetSpellInfo(id)
    return info and info.name
end
ns.SpellName = SpellName

local function IsKnown(id)
    -- FindSpellBookSlotForSpell is used by shipped Forever addons;
    -- IsSpellKnown is only documented, hence the pcall.
    if C_SpellBook.FindSpellBookSlotForSpell and C_SpellBook.FindSpellBookSlotForSpell(id, true) ~= nil then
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
    return name ~= nil and C_Spell.GetSpellInfo(name) ~= nil
end
ns.IsKnown = IsKnown

local function ActiveMouse()
    return ns.MICE[RoleBindDB.mouse]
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

-- The per-character setting (RoleBindCharDB.gear[kind] = true / false) wins
-- over detection. When neither is available nothing is filtered out.
function ns.HasGear(kind)
    local forced = RoleBindCharDB.gear[kind]
    if forced ~= nil then
        return forced
    end
    return ns.DetectGear(kind) ~= false
end

-- The talent tree (1..3) of the character, or nil when it cannot be told.
-- Seen in game (/rolebind check, 2026-11-26): the client has one
-- specialization per class ("Rogue"), with 0 points, so
-- C_SpecializationInfo.GetSpecializationInfo cannot tell the trees apart;
-- the talents live in C_Traits as one tree for the whole class (54 nodes
-- on that rogue), where telling a node's talent tab needs a table of every
-- talent. Hekili Forever has that table and publishes its answer
-- as Hekili.State.spec.key (seen in game: "combat" gave tree 2), so with
-- it installed and switched on its tree is used; without it the tree is
-- chosen by hand in the Roles tab.
function ns.DetectSpec()
    local _, class = UnitClass("player")
    local specs = (RoleBindClassData[class] or {}).specs
    if not specs or ns.HekiliState() ~= "on" then
        return nil
    end
    local ok, key = pcall(function()
        return Hekili.State.spec.key
    end)
    if ok and type(key) == "string" then
        if key == "guardian" then
            key = "feral" -- Hekili splits the druid's Feral tree into cat and bear
        end
        for index, name in ipairs(specs) do
            if name:lower():gsub(" ", "_") == key then
                return index
            end
        end
    end
    return nil
end

-- The tree candidates with `spec` are checked against: the per-character
-- setting (RoleBindCharDB.spec = 1..3) wins over detection. When it is not
-- known those candidates are skipped, so the table behaves as without them.
function ns.Spec()
    return RoleBindCharDB.spec or ns.DetectSpec()
end

-- The display name of a tree of this class (ClassData `specs`).
function ns.SpecName(spec)
    local _, class = UnitClass("player")
    local data = RoleBindClassData[class]
    local name = data and data.specs and data.specs[spec]
    return name and ns.L[name] or tostring(spec)
end

-- The tree a role's known candidate is waiting for, when the character's
-- tree is another one or not known: why the role can be empty.
function ns.NeedsSpec(role)
    local _, class = UnitClass("player")
    local data = RoleBindClassData[class]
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
    local macro = RoleBindCharDB.macros[role]
    if macro then
        return { kind = "macro", text = macro, name = "custom macro" }
    end

    local override = RoleBindCharDB.overrides[role]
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
    local data = RoleBindClassData[class]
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
    for _, candidate in ipairs(candidates or {}) do
        local options = type(candidate) == "table" and candidate or { spell = candidate }
        local id = data.spells[options.spell].id
        local name = SpellName(id)
        local known = name and (options.pet and IsPetSpellKnown(id) or not options.pet and IsKnown(id))
        if known and (not options.gear or ns.HasGear(options.gear))
            and (not options.spec or ns.Spec() == options.spec)
            -- `solo`: the key a chained spell gets when chaining is off.
            and (not options.solo or RoleBindDB.noChain) then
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
                local clause = {
                    id = id, name = name, cond = cond, target = options.target,
                    mouseover = options.mouseover, toggle = options.toggle,
                    stopcasting = options.stopcasting, stopattack = options.stopattack,
                    cancelform = options.cancelform, attack = options.attack,
                    first = not RoleBindDB.noChain and options.first and KnownNames(data, options.first) or nil,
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
        -- Nothing from the class: the character's racial for this role.
        for _, id in ipairs(ns.RACIALS[role] or {}) do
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

-- A racial whose own role is taken by a class spell moves to a role that is
-- empty on this character and has a key, so it is never left without one.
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
    extra    = { "extra_1", "extra_2", "extra_3", "extra_4", "extra_5", "extra_6" },
}
local SEARCH = {
    reaction = { "reaction", "extra", "utility", "rotation" },
    rotation = { "rotation", "extra", "reaction", "utility" },
    utility  = { "utility", "extra" },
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

-- role -> action for every racial that had to move. Home roles are walked
-- in the fixed order of ns.ROLES so the result never depends on table order.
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
                for _, kind in ipairs(SEARCH[KIND_OF[home]]) do
                    for _, role in ipairs(KINDS[kind]) do
                        if not placed and not moved[role] and HasKey(role) and not ResolveOwn(role) then
                            moved[role] = RacialAction(id, name, home)
                            moved[role].moved = true
                            placed = true
                        end
                    end
                end
            end
        end
    end
    return moved
end

local function ResolveBase(role)
    return ResolveOwn(role) or MovedRacials()[role]
end

-- Roles whose macro first picks an enemy and starts auto-attack.
local ATTACK_ROLES = { builder = true, finisher = true, dot = true }

local function ResolveRole(role)
    local action = ResolveBase(role)
    if action and action.kind == "spell" then
        action.attack = ATTACK_ROLES[role] or false
        for _, clause in ipairs(action.clauses or {}) do
            action.attack = action.attack or clause.attack or false
        end
    end
    return action
end
ns.ResolveRole = ResolveRole

-- Builds the full plan without touching any binding (safe in combat).
-- Each row: { entry, key, keyLabel, action }.
function ns.Plan()
    local rows = {}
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
        row.action = ResolveRole(entry.role)
        -- A moved racial is not the role's spell: the entry's target (e.g.
        -- focus for the interrupt) does not apply to it.
        if row.action and entry.target and not row.action.moved then
            row.action.target = entry.target
            for _, clause in ipairs(row.action.clauses or {}) do
                clause.target = entry.target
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

-- One clause of a /cast line: its conditions and the spell name.
local function ClauseText(clause)
    local name = (clause.toggle and "!" or "") .. clause.name
    local own = Bracket(clause.cond, clause.guard)
    local where
    if clause.target then
        where = Bracket("@" .. clause.target, clause.cond, clause.guard)
    elseif clause.mouseover == "harm" and RoleBindDB.mouseover then
        -- The enemy under the cursor when there is one, else the target.
        where = Bracket("@mouseover,harm,nodead", clause.cond, clause.guard) .. (own ~= "" and own or "[]")
    elseif clause.mouseover == "help" and RoleBindDB.mouseover then
        -- The friend under the cursor, else a friendly target, else yourself.
        where = Bracket("@mouseover,help,nodead", clause.cond, clause.guard)
            .. Bracket("help,nodead", clause.cond, clause.guard)
            .. Bracket("@player", clause.cond, clause.guard)
    elseif clause.mouseover == "help" then
        where = Bracket("help,nodead", clause.cond, clause.guard) .. Bracket("@player", clause.cond, clause.guard)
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
-- leave the form, then the spells. Several /cast lines on one key: the game
-- casts the first that can be cast (and any that skips the global cooldown).
-- TODO (sources disagree): every command is documented on the wiki in
-- general; that they behave like this in Forever comes from guides. In
-- particular the wiki's "Making a macro" page says a failed cast blocks the
-- lines after it, while the guides rely on the next /cast going off; `first`
-- is only used where a guide does.
local function MacroText(action)
    if action.kind == "macro" then
        return action.text
    end
    if action.kind == "item" then
        return "/use item:" .. action.id
    end
    local clauses = action.clauses or { action }
    local _, class = UnitClass("player")
    local data = RoleBindClassData[class] or {}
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
    elseif action.attack then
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

    local casts = {}
    for index, clause in ipairs(clauses) do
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
    local cast = "/cast " .. table.concat(casts, "; ")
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
        button = CreateFrame("Button", "RoleBindMacro" .. index, UIParent, "SecureActionButtonTemplate")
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

-- While a role sits on the plain wheel the camera cannot be zoomed with it,
-- so Shift + wheel zooms instead. The raw key names, not the mouse profile's:
-- the zoom keeps the direction the game gives it.
local ZOOM = { MOUSEWHEELUP = "CAMERAZOOMIN", MOUSEWHEELDOWN = "CAMERAZOOMOUT" }

-- Must only be called out of combat (Core guards this).
-- Returns the plan that was applied.
function ns.ApplyBindings()
    ClearOverrideBindings(owner)
    local rows = ns.Plan()
    if not RoleBindCharDB.enabled then
        return rows
    end
    local bound = {}
    for index, row in ipairs(rows) do
        local action = row.action
        if row.key and action then
            -- Every key clicks one of our buttons, even for a plain spell:
            -- the click is what lets the overlay know the key was pressed.
            local button = MacroButton(index, MacroText(action))
            button.boundKey = row.key
            SetOverrideBindingClick(owner, false, row.key, button:GetName(), "LeftButton")
            bound[row.key] = true
        end
    end
    -- Both directions as soon as one is taken (a class without an interrupt
    -- leaves wheel up alone), so zooming in and out stay on the same keys.
    if bound.MOUSEWHEELUP or bound.MOUSEWHEELDOWN then
        for key, command in pairs(ZOOM) do
            -- A role of the player's own on Shift + wheel wins, and so does
            -- a game keybind there (zoom the other way round, for one).
            if not bound["SHIFT-" .. key] and GetBindingAction("SHIFT-" .. key) == "" then
                SetOverrideBinding(owner, false, "SHIFT-" .. key, command)
            end
        end
    end
    return rows
end
