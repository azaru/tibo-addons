-- Default role -> key template. License: GPL-3.0-or-later.
local _, ns = ...

-- One entry per bind. Exactly one of:
--   mouse = <button id from the active mouse profile>
--   key   = <WoW key name, modifiers as ALT-CTRL-SHIFT-KEY>
-- Optional: target = unit for a generated "/cast [@unit]" macro.
-- Optional: mod = "SHIFT-" | "CTRL-" | "ALT-" | "META-" for a mouse entry.
-- The saved copy lives in TiboRoleBindDB.template (account-wide). A character can
-- differ from it on single slots: TiboRoleBindCharDB.keys[<slot id>] is either a
-- replacement entry or { none = true, <slot> } ("nothing here"); the slot id
-- is "k:<WoW key>" or "m:<mod><mouse button id>". Read the layout in effect
-- through ns.Template() (read-only for callers); every change goes through
-- the functions below.
--
-- Placement assumes WASD movement and a right-handed mouse (a design choice,
-- not something measured):
--   thumb buttons   cost no movement finger: the two most pressed roles
--   wheel           fast but imprecise: reactions (interrupt, stun)
--   E / Q / R / F   index and ring finger, next to WASD: frequent or timed
--   1-3, 5, V, C    a stretch: planned or rare presses
--   wheel tilt      awkward: rare presses
--   the two buttons by the left click (G502: G10, G11)   among the best,
--   by the player's ranking (2026-11-28); the one behind the wheel is not
-- Which thumb button is easier depends on the grip; no source settles it.
-- The builder is on the back one at the player's request.
-- Free slot 1 holds each class's most used ability without a role (Shank,
-- Sunder Armor...), so it sits on F, next to the movement keys; utility, a
-- situational role, moved to 4. The other free slots take the best keys that
-- were left, in the order keybinding guides rank them
-- (docs/research-phase5.md): T / G / 5 / V, then X / Z, then the Shift layer.
-- `alt`: the key an entry takes on a mouse without that button (and the key
-- the entry it displaces takes); ns.DefaultTemplate applies and removes it.
ns.DEFAULT_TEMPLATE = {
    { role = "builder",         mouse = "THUMB_BACK" },
    { role = "finisher",        mouse = "THUMB_FRONT" },
    { role = "interrupt",       mouse = "WHEEL_UP" },
    { role = "stun_main",       mouse = "WHEEL_DOWN" },
    { role = "defensive_minor", mouse = "MIDDLE" },
    { role = "panic",           mouse = "G6" },
    { role = "mobility",        mouse = "TILT_LEFT" },
    { role = "cc_long",         mouse = "TILT_RIGHT" },
    -- The two buttons by the left click are among the best on the mouse
    -- (the player's own ranking): the emergency defensive and the second
    -- most pressed free slot. The button behind the wheel, an awkward one,
    -- holds the potion.
    { role = "defensive_major", mouse = "G7", alt = "V" },
    { role = "extra_2",         mouse = "G8", alt = "5" },
    { role = "potion",          mouse = "G9" },
    { role = "opener",          key = "Q" },
    { role = "cc_quick",        key = "E" },
    { role = "aoe",             key = "R" },
    { role = "extra_1",         key = "F" },
    { role = "cd_offensive",    key = "1" },
    { role = "dot",             key = "2" },
    { role = "maintain_buff",   key = "3" },
    { role = "self_heal_ooc",   key = "C" },
    { role = "mount",           key = "SHIFT-Z" },
    { role = "utility",         key = "4" },
    { role = "extra_3",         key = "T" },
    { role = "extra_4",         key = "G" },
    { role = "extra_5",         key = "5", alt = "SHIFT-1" },
    { role = "extra_6",         key = "V", alt = "SHIFT-4" },
    { role = "extra_7",         key = "X" },
    { role = "extra_8",         key = "Z" },
    -- Shift layer: the other version of the key under it (Heroic Strike /
    -- Cleave), then cooldowns and preparation (stances, auras, buffs).
    { role = "extra_9",         key = "SHIFT-T" },
    { role = "extra_10",        key = "SHIFT-R" },
    { role = "extra_11",        key = "SHIFT-F" },
    { role = "extra_12",        key = "SHIFT-2" },
    { role = "extra_13",        key = "SHIFT-C" },
    { role = "extra_14",        key = "SHIFT-V" },
    { role = "extra_15",        key = "SHIFT-X" },
    -- Ctrl, not Shift: Shift + wheel zooms the camera.
    { role = "interrupt",       mouse = "WHEEL_UP", mod = "CTRL-", target = "focus" },
    { role = "zoom_in",         mouse = "WHEEL_UP", mod = "SHIFT-" },
    { role = "zoom_out",        mouse = "WHEEL_DOWN", mod = "SHIFT-" },
}

local EMPTY = {}
local NEXT_TARGET = { player = "focus", focus = "mouseover" } -- nil -> player -> focus -> mouseover -> nil
local version = 0 -- bumped by every change made here
local state

local function CopyTable(source)
    local copy = {}
    for key, value in pairs(source) do
        copy[key] = type(value) == "table" and CopyTable(value) or value
    end
    return copy
end

-- The default template for a keyboard profile (the active one when left
-- out). A profile whose letters sit elsewhere names, in `swap`, the key that
-- is at the physical place the template meant.
function ns.DefaultTemplate(keyboard)
    local swap = (ns.KEYBOARDS[keyboard or TiboRoleBindDB.keyboard] or EMPTY).swap or EMPTY
    local template = CopyTable(ns.DEFAULT_TEMPLATE)
    -- A mouse without one of the buttons: the entry goes to its `alt` key,
    -- and the entry that had that key to its own.
    local has, taken = {}, {}
    for _, def in ipairs((ns.MICE[TiboRoleBindDB.mouse] or EMPTY).buttons or EMPTY) do
        has[def.id] = true
    end
    for _, entry in ipairs(template) do
        if entry.mouse and entry.alt and not has[entry.mouse] then
            entry.mouse, entry.key = nil, entry.alt
            taken[entry.alt] = entry
        end
    end
    for _, entry in ipairs(template) do
        if entry.key and entry.alt and taken[entry.key] and taken[entry.key] ~= entry then
            entry.key = entry.alt
        end
        entry.alt = nil
    end
    for _, entry in ipairs(template) do
        if entry.key then
            local prefix, base = entry.key:match("^(.-)([^-]+)$")
            -- The Shift layer sits on the modifier the player chose.
            if prefix == "SHIFT-" then
                prefix = ns.LayerModifier()
            end
            entry.key = prefix .. (swap[base] or base)
        end
    end
    return template
end

-- The modifier of the second layer of keys (the default template's Shift
-- keys): TiboRoleBindDB.layerMod, "SHIFT-" when unset.
function ns.LayerModifier()
    return TiboRoleBindDB.layerMod or "SHIFT-"
end

local function SameTemplate(a, b)
    if #a ~= #b then
        return false
    end
    for index, entry in ipairs(a) do
        local other = b[index]
        if entry.role ~= other.role or entry.key ~= other.key or entry.mouse ~= other.mouse
            or entry.mod ~= other.mod or entry.target ~= other.target or entry.rank ~= other.rank then
            return false
        end
    end
    return true
end

-- Switches the keyboard profile. A layout still at the old keyboard's
-- default follows to the new one's; a layout the player changed stays.
function ns.SetKeyboard(id)
    local untouched = SameTemplate(TiboRoleBindDB.template, ns.DefaultTemplate())
    TiboRoleBindDB.keyboard = id
    if untouched then
        TiboRoleBindDB.template = ns.DefaultTemplate()
    end
end

local function SlotId(slot)
    return slot.key and ("k:" .. slot.key) or ("m:" .. (slot.mod or "") .. slot.mouse)
end

-- First entry of `list` on the slot: the same slot, or the same WoW key (a
-- mouse button that sends F10 and the keyboard's F10 are one slot).
local function Find(list, slot)
    local id, wanted = SlotId(slot), ns.ResolvedKey(slot)
    for index, entry in ipairs(list) do
        if SlotId(entry) == id or (wanted and ns.ResolvedKey(entry) == wanted) then
            return index, entry
        end
    end
end

-- Account template with this character's differences applied. A difference
-- with a role that no longer exists is ignored; one on a mouse button the
-- active profile lacks is kept, like the same entry in the account template.
local function Build(template, keys)
    local s = { template = template, keys = keys, mouse = TiboRoleBindDB.mouse, wheel = TiboRoleBindDB.invertWheel,
        version = version, diffs = {}, byKey = {}, count = 0, list = template }
    for id, diff in pairs(keys or EMPTY) do
        if (diff.none or ns.ROLE_SET[diff.role]) and (diff.key or diff.mouse) then
            s.diffs[id] = diff
            s.count = s.count + 1
            local resolved = ns.ResolvedKey(diff)
            if resolved then
                s.byKey[resolved] = diff
            end
        end
    end
    if s.count == 0 then
        return s
    end
    -- A replacement takes the place of the account entry it covers.
    local list, placed = {}, {}
    for _, entry in ipairs(template) do
        local diff = s.diffs[SlotId(entry)] or s.byKey[ns.ResolvedKey(entry) or ""]
        if not diff then
            list[#list + 1] = entry
        elseif not placed[diff] then
            placed[diff] = true
            if not diff.none then
                list[#list + 1] = diff
            end
        end
    end
    local ids = {}
    for id, diff in pairs(s.diffs) do
        if not placed[diff] and not diff.none then
            ids[#ids + 1] = id
        end
    end
    table.sort(ids)
    for _, id in ipairs(ids) do
        list[#list + 1] = s.diffs[id]
    end
    s.list = list
    return s
end

-- Cached until the account template, the differences, the mouse profile or
-- the wheel setting change (the last two change which entries share a key).
local function State()
    local keys = TiboRoleBindCharDB.keys
    if not (state and state.template == TiboRoleBindDB.template and state.keys == keys and state.version == version
        and state.mouse == TiboRoleBindDB.mouse and state.wheel == TiboRoleBindDB.invertWheel) then
        state = Build(TiboRoleBindDB.template, keys)
    end
    return state
end

-- The template in effect for this character. Read-only: callers must not
-- change it or its entries.
function ns.Template()
    return State().list
end

-- This character's difference on the slot ({ none = true } = nothing here),
-- the account's entry on it, and how many differences there are.
function ns.CharDiff(slot)
    local s = State()
    return s.diffs[SlotId(slot)] or s.byKey[ns.ResolvedKey(slot) or ""]
end

function ns.AccountEntry(slot)
    local _, entry = Find(TiboRoleBindDB.template, slot)
    return entry
end

function ns.CharDiffCount()
    return State().count
end

local function Fresh(slot, role, target, rank)
    return { role = role, key = slot.key, mouse = slot.mouse, mod = slot.mod, target = target, rank = rank }
end

local function DropDiff(slot)
    local id, wanted = SlotId(slot), ns.ResolvedKey(slot)
    for key, diff in pairs(TiboRoleBindCharDB.keys or EMPTY) do
        if key == id or (wanted and ns.ResolvedKey(diff) == wanted) then
            TiboRoleBindCharDB.keys[key] = nil
        end
    end
end

-- Whether `entry` (nil = nothing) is what the account has on the slot.
local function IsAccountKey(slot, entry)
    local _, base = Find(TiboRoleBindDB.template, slot)
    if entry then
        return base ~= nil and base.role == entry.role and base.target == entry.target and base.rank == entry.rank
    end
    return base == nil
end

-- Makes `entry` (nil = nothing) this character's choice for the slot; no
-- difference is kept when it is what the account has.
local function SetCharSlot(slot, entry)
    local same = IsAccountKey(slot, entry)
    DropDiff(slot)
    if not same then
        TiboRoleBindCharDB.keys = TiboRoleBindCharDB.keys or {}
        TiboRoleBindCharDB.keys[SlotId(slot)] = entry or { none = true, key = slot.key, mouse = slot.mouse, mod = slot.mod }
    end
    version = version + 1
end

-- Gives the slot a role (nil: nothing). The key's previous entry goes and its
-- target is kept; the role's other keys stay. `perChar` stores the change as
-- this character's difference instead of editing the account template.
-- Returns true when an account edit hit a slot where this character has its
-- own key, which keeps winning here.
function ns.SetSlot(slot, role, perChar)
    ns.BackupTemplate() -- one level of undo for single key changes too
    if perChar then
        local _, shown = Find(ns.Template(), slot)
        SetCharSlot(slot, role and Fresh(slot, role, shown and shown.target))
        return false
    end
    local index, old = Find(TiboRoleBindDB.template, slot)
    if index then
        table.remove(TiboRoleBindDB.template, index)
    end
    if role then
        table.insert(TiboRoleBindDB.template, Fresh(slot, role, old and old.target))
    end
    version = version + 1
    return ns.CharDiff(slot) ~= nil
end

-- Next target of the slot's entry; same scopes and return value as SetSlot.
function ns.CycleTarget(slot, perChar)
    ns.BackupTemplate()
    -- The target belongs to the key on screen: when that is this character's
    -- own key, it changes there whatever the scope (the account may have
    -- nothing on the slot).
    perChar = perChar or ns.CharDiff(slot) ~= nil
    local _, entry = Find(perChar and ns.Template() or TiboRoleBindDB.template, slot)
    if entry then
        local target = entry.target == nil and "player" or NEXT_TARGET[entry.target]
        if perChar then
            SetCharSlot(slot, Fresh(slot, entry.role, target, entry.rank))
        else
            entry.target = target
            version = version + 1
        end
    end
    return not perChar and ns.CharDiff(slot) ~= nil
end

-- Next rank of the slot's entry: the highest (nil), then 1, 2... up to one
-- below `top`, the highest the character knows. Same scopes and return value
-- as CycleTarget; a change of role drops the rank (Fresh in SetSlot).
function ns.CycleRank(slot, perChar, top)
    ns.BackupTemplate()
    perChar = perChar or ns.CharDiff(slot) ~= nil
    local _, entry = Find(perChar and ns.Template() or TiboRoleBindDB.template, slot)
    if entry then
        local rank = (entry.rank or 0) + 1
        if rank >= (top or 0) then
            rank = nil
        end
        if perChar then
            SetCharSlot(slot, Fresh(slot, entry.role, entry.target, rank))
        else
            entry.rank = rank
            version = version + 1
        end
    end
    return not perChar and ns.CharDiff(slot) ~= nil
end

-- Sets the target ("player", "focus", "mouseover" or nil for the default)
-- or the rank (nil for the highest) of the slot's entry, for the window's
-- lists. Same scopes and return value as CycleTarget.
local function SetField(slot, perChar, field, value)
    ns.BackupTemplate()
    perChar = perChar or ns.CharDiff(slot) ~= nil
    local _, entry = Find(perChar and ns.Template() or TiboRoleBindDB.template, slot)
    if entry then
        if perChar then
            local target, rank = entry.target, entry.rank
            if field == "target" then
                target = value
            else
                rank = value
            end
            SetCharSlot(slot, Fresh(slot, entry.role, target, rank))
        else
            entry[field] = value
            version = version + 1
        end
    end
    return not perChar and ns.CharDiff(slot) ~= nil
end

function ns.SetTarget(slot, perChar, target)
    return SetField(slot, perChar, "target", target)
end

function ns.SetRank(slot, perChar, rank)
    return SetField(slot, perChar, "rank", rank)
end

-- This character goes back to the account's key on that slot.
function ns.UseAccountKey(slot)
    ns.BackupTemplate()
    DropDiff(slot)
    version = version + 1
end

-- Replaces the account template (after the old one is saved for undo).
function ns.SetAccountTemplate(template)
    ns.BackupTemplate()
    TiboRoleBindDB.template = template
    -- A difference that now equals the account's key is no difference.
    for id, diff in pairs(TiboRoleBindCharDB.keys or EMPTY) do
        if IsAccountKey(diff, not diff.none and diff or nil) then
            TiboRoleBindCharDB.keys[id] = nil
        end
    end
    version = version + 1
end

-- Undo: one level. The account template goes to TiboRoleBindDB, this
-- character's differences to TiboRoleBindCharDB; the serial tells which
-- character's differences belong to the saved account template.
function ns.BackupTemplate()
    TiboRoleBindDB.templateBackup = CopyTable(TiboRoleBindDB.template)
    TiboRoleBindDB.backupSerial = (TiboRoleBindDB.backupSerial or 0) + 1
    TiboRoleBindCharDB.keysBackup = CopyTable(TiboRoleBindCharDB.keys or EMPTY)
    TiboRoleBindCharDB.keysBackupSerial = TiboRoleBindDB.backupSerial
    TiboRoleBindDB.layerModBackup = ns.LayerModifier()
end

function ns.HasBackup()
    return TiboRoleBindDB.templateBackup ~= nil
end

-- Swaps the current layout and the saved one, so doing it twice comes back.
function ns.RestoreTemplate()
    local backup = TiboRoleBindDB.templateBackup
    if not backup then
        return false
    end
    -- Roles removed since the backup was made go, as InitDB does.
    for index = #backup, 1, -1 do
        if not ns.ROLE_SET[backup[index].role] then
            table.remove(backup, index)
        end
    end
    TiboRoleBindDB.templateBackup, TiboRoleBindDB.template = TiboRoleBindDB.template, backup
    -- The second layer's modifier goes with the layout it was saved with.
    local layer = TiboRoleBindDB.layerModBackup or ns.LayerModifier()
    TiboRoleBindDB.layerModBackup = ns.LayerModifier()
    TiboRoleBindDB.layerMod = layer ~= "SHIFT-" and layer or nil
    if TiboRoleBindCharDB.keysBackup and TiboRoleBindCharDB.keysBackupSerial == TiboRoleBindDB.backupSerial then
        TiboRoleBindCharDB.keysBackup, TiboRoleBindCharDB.keys = TiboRoleBindCharDB.keys or {}, TiboRoleBindCharDB.keysBackup
    end
    version = version + 1
    return true
end

-- Drops every difference of this character (after saving them for undo).
function ns.DropCharDiffs()
    ns.BackupTemplate()
    TiboRoleBindCharDB.keys = {}
    version = version + 1
end

-- Moves the second layer to another modifier: every key on the old one, in
-- the account template and in this character's differences, goes to the same
-- key on the new one unless that key is taken. Mouse entries stay. Other
-- characters keep their own differences as they were.
function ns.SetLayerModifier(mod)
    local old = ns.LayerModifier()
    if mod == old then
        return
    end
    local function Moved(list)
        local taken = {}
        for _, entry in pairs(list) do
            taken[entry.key or ""] = true
        end
        local copy = {}
        for id, entry in pairs(list) do
            entry = CopyTable(entry)
            local key = entry.key and entry.key:sub(1, #old) == old and (mod .. entry.key:sub(#old + 1))
            if key and not taken[key] then
                entry.key = key
                id = type(id) == "string" and ("k:" .. key) or id
            end
            copy[id] = entry
        end
        return copy
    end
    local template = Moved(TiboRoleBindDB.template)
    ns.BackupTemplate()
    if TiboRoleBindCharDB.keys then
        TiboRoleBindCharDB.keys = Moved(TiboRoleBindCharDB.keys)
    end
    TiboRoleBindDB.layerMod = mod ~= "SHIFT-" and mod or nil
    TiboRoleBindDB.template = template
    version = version + 1
end

-- Where the default layout had these roles before 2026-11-28 ("m:" a mouse
-- button, else a key as the default template writes it).
local OLD_PLACES = { extra_2 = "5", defensive_major = "V", potion = "m:G7", extra_5 = "X", extra_6 = "Z",
    extra_7 = "SHIFT-T", extra_8 = "SHIFT-R", extra_9 = "SHIFT-F", extra_10 = "SHIFT-2", extra_11 = "SHIFT-1",
    extra_12 = "SHIFT-4" }

-- A saved layout follows the default's move of those roles: each one still
-- at its old default place goes to the new one, unless the player has
-- something else there (then it stays, and so does whatever was to take its
-- place).
function ns.FollowDefaultMoves()
    local swap = (ns.KEYBOARDS[TiboRoleBindDB.keyboard] or EMPTY).swap or EMPTY
    local target = {}
    for _, entry in ipairs(ns.DefaultTemplate()) do
        if OLD_PLACES[entry.role] and not target[entry.role] then
            target[entry.role] = entry
        end
    end
    local moves, occupied = {}, {}
    for _, entry in ipairs(TiboRoleBindDB.template) do
        local old, key, mouse = OLD_PLACES[entry.role], nil, nil
        if old and old:sub(1, 2) == "m:" then
            mouse = old:sub(3)
        elseif old then
            local prefix, base = old:match("^(.-)([^-]+)$")
            key = (prefix == "SHIFT-" and ns.LayerModifier() or prefix) .. (swap[base] or base)
        end
        if old and target[entry.role] and entry.key == key and entry.mouse == mouse and not entry.mod then
            moves[#moves + 1] = { entry = entry, to = target[entry.role] }
        else
            occupied[SlotId(entry)] = true
        end
    end
    local changed = true
    while changed do
        changed = false
        for index = #moves, 1, -1 do
            local move = moves[index]
            if occupied[SlotId(move.to)] then
                occupied[SlotId(move.entry)] = true
                table.remove(moves, index)
                changed = true
            end
        end
    end
    for _, move in ipairs(moves) do
        move.entry.key, move.entry.mouse = move.to.key, move.to.mouse
    end
    version = version + 1
end

-- Makes the key of `slot` cast `value` ("spell:<id>" or "item:<id>") on this
-- character. A key with a role gets that role's spell chosen (every key of
-- the role follows). A key without one takes a free slot that casts nothing
-- on this character, as this character's own key, so the account layout and
-- the other characters are untouched. Returns the role, or nil when no free
-- slot is left.
function ns.CastOnSlot(slot, value)
    local _, entry = Find(ns.Template(), slot)
    local role = entry and entry.role
    if not role then
        local used = {}
        for _, other in ipairs(ns.Template()) do
            used[other.role] = true
        end
        for number = 15, 1, -1 do
            local name = "extra_" .. number
            if not TiboRoleBindCharDB.overrides[name] and not TiboRoleBindCharDB.macros[name] and not ns.ResolveRole(name) then
                role = role or name
                if not used[name] then
                    role = name -- one no key uses at all is the best choice
                    break
                end
            end
        end
        if not role then
            return nil
        end
        ns.SetSlot(slot, role, true)
    end
    TiboRoleBindCharDB.overrides[role] = value
    TiboRoleBindCharDB.macros[role] = nil
    return role
end
