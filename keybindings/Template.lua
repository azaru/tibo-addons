-- Default role -> key template. License: GPL-3.0-or-later.
local _, ns = ...

-- One entry per bind. Exactly one of:
--   mouse = <button id from the active mouse profile>
--   key   = <WoW key name, modifiers as ALT-CTRL-SHIFT-KEY>
-- Optional: target = unit for a generated "/cast [@unit]" macro.
-- Optional: mod = "SHIFT-" | "CTRL-" | "ALT-" | "META-" for a mouse entry.
-- The saved copy lives in RoleBindDB.template (account-wide). A character can
-- differ from it on single slots: RoleBindCharDB.keys[<slot id>] is either a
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
--   1-3, V, C       a stretch: planned or rare presses
--   wheel tilt, G7, G8   awkward: rare presses
-- Which thumb button is easier depends on the grip; no source settles it.
-- The builder is on the back one at the player's request.
-- Free slot 1 holds each class's most used ability without a role (Shank,
-- Sunder Armor...), so it sits on F, next to the movement keys; utility, a
-- situational role, moved to 4. The other free slots take the best keys that
-- were left, in the order keybinding guides rank them
-- (docs/research-phase5.md): 5 / T / G, then X / Z.
ns.DEFAULT_TEMPLATE = {
    { role = "builder",         mouse = "THUMB_BACK" },
    { role = "finisher",        mouse = "THUMB_FRONT" },
    { role = "interrupt",       mouse = "WHEEL_UP" },
    { role = "stun_main",       mouse = "WHEEL_DOWN" },
    { role = "defensive_minor", mouse = "MIDDLE" },
    { role = "panic",           mouse = "G6" },
    { role = "mobility",        mouse = "TILT_LEFT" },
    { role = "cc_long",         mouse = "TILT_RIGHT" },
    { role = "potion",          mouse = "G7" },
    { role = "opener",          key = "Q" },
    { role = "cc_quick",        key = "E" },
    { role = "aoe",             key = "R" },
    { role = "extra_1",         key = "F" },
    { role = "cd_offensive",    key = "1" },
    { role = "dot",             key = "2" },
    { role = "maintain_buff",   key = "3" },
    { role = "defensive_major", key = "V" },
    { role = "self_heal_ooc",   key = "C" },
    { role = "mount",           key = "SHIFT-Z" },
    { role = "utility",         key = "4" },
    { role = "extra_2",         key = "5" },
    { role = "extra_3",         key = "T" },
    { role = "extra_4",         key = "G" },
    { role = "extra_5",         key = "X" },
    { role = "extra_6",         key = "Z" },
    -- Shift layer: the other version of the key under it (Heroic Strike /
    -- Cleave), then cooldowns and preparation (stances, auras, buffs).
    { role = "extra_7",         key = "SHIFT-T" },
    { role = "extra_8",         key = "SHIFT-R" },
    { role = "extra_9",         key = "SHIFT-F" },
    { role = "extra_10",        key = "SHIFT-2" },
    { role = "extra_11",        key = "SHIFT-1" },
    { role = "extra_12",        key = "SHIFT-4" },
    { role = "extra_13",        key = "SHIFT-C" },
    { role = "extra_14",        key = "SHIFT-V" },
    { role = "extra_15",        key = "SHIFT-X" },
    -- Ctrl, not Shift: Shift + wheel zooms the camera (Apply.lua).
    { role = "interrupt",       mouse = "WHEEL_UP", mod = "CTRL-", target = "focus" },
}

local EMPTY = {}
local NEXT_TARGET = { player = "focus" } -- nil -> player -> focus -> nil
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
    local swap = (ns.KEYBOARDS[keyboard or RoleBindDB.keyboard] or EMPTY).swap or EMPTY
    local template = CopyTable(ns.DEFAULT_TEMPLATE)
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
-- keys): RoleBindDB.layerMod, "SHIFT-" when unset.
function ns.LayerModifier()
    return RoleBindDB.layerMod or "SHIFT-"
end

local function SameTemplate(a, b)
    if #a ~= #b then
        return false
    end
    for index, entry in ipairs(a) do
        local other = b[index]
        if entry.role ~= other.role or entry.key ~= other.key or entry.mouse ~= other.mouse
            or entry.mod ~= other.mod or entry.target ~= other.target then
            return false
        end
    end
    return true
end

-- Switches the keyboard profile. A layout still at the old keyboard's
-- default follows to the new one's; a layout the player changed stays.
function ns.SetKeyboard(id)
    local untouched = SameTemplate(RoleBindDB.template, ns.DefaultTemplate())
    RoleBindDB.keyboard = id
    if untouched then
        RoleBindDB.template = ns.DefaultTemplate()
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
    local s = { template = template, keys = keys, mouse = RoleBindDB.mouse, wheel = RoleBindDB.invertWheel,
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
    local keys = RoleBindCharDB.keys
    if not (state and state.template == RoleBindDB.template and state.keys == keys and state.version == version
        and state.mouse == RoleBindDB.mouse and state.wheel == RoleBindDB.invertWheel) then
        state = Build(RoleBindDB.template, keys)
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
    local _, entry = Find(RoleBindDB.template, slot)
    return entry
end

function ns.CharDiffCount()
    return State().count
end

local function Fresh(slot, role, target)
    return { role = role, key = slot.key, mouse = slot.mouse, mod = slot.mod, target = target }
end

local function DropDiff(slot)
    local id, wanted = SlotId(slot), ns.ResolvedKey(slot)
    for key, diff in pairs(RoleBindCharDB.keys or EMPTY) do
        if key == id or (wanted and ns.ResolvedKey(diff) == wanted) then
            RoleBindCharDB.keys[key] = nil
        end
    end
end

-- Whether `entry` (nil = nothing) is what the account has on the slot.
local function IsAccountKey(slot, entry)
    local _, base = Find(RoleBindDB.template, slot)
    if entry then
        return base ~= nil and base.role == entry.role and base.target == entry.target
    end
    return base == nil
end

-- Makes `entry` (nil = nothing) this character's choice for the slot; no
-- difference is kept when it is what the account has.
local function SetCharSlot(slot, entry)
    local same = IsAccountKey(slot, entry)
    DropDiff(slot)
    if not same then
        RoleBindCharDB.keys = RoleBindCharDB.keys or {}
        RoleBindCharDB.keys[SlotId(slot)] = entry or { none = true, key = slot.key, mouse = slot.mouse, mod = slot.mod }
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
    local index, old = Find(RoleBindDB.template, slot)
    if index then
        table.remove(RoleBindDB.template, index)
    end
    if role then
        table.insert(RoleBindDB.template, Fresh(slot, role, old and old.target))
    end
    version = version + 1
    return ns.CharDiff(slot) ~= nil
end

-- Next target of the slot's entry; same scopes and return value as SetSlot.
function ns.CycleTarget(slot, perChar)
    ns.BackupTemplate()
    local _, entry = Find(perChar and ns.Template() or RoleBindDB.template, slot)
    if entry then
        local target = entry.target == nil and "player" or NEXT_TARGET[entry.target]
        if perChar then
            SetCharSlot(slot, Fresh(slot, entry.role, target))
        else
            entry.target = target
            version = version + 1
        end
    end
    return not perChar and ns.CharDiff(slot) ~= nil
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
    RoleBindDB.template = template
    -- A difference that now equals the account's key is no difference.
    for id, diff in pairs(RoleBindCharDB.keys or EMPTY) do
        if IsAccountKey(diff, not diff.none and diff or nil) then
            RoleBindCharDB.keys[id] = nil
        end
    end
    version = version + 1
end

-- Undo: one level. The account template goes to RoleBindDB, this
-- character's differences to RoleBindCharDB; the serial tells which
-- character's differences belong to the saved account template.
function ns.BackupTemplate()
    RoleBindDB.templateBackup = CopyTable(RoleBindDB.template)
    RoleBindDB.backupSerial = (RoleBindDB.backupSerial or 0) + 1
    RoleBindCharDB.keysBackup = CopyTable(RoleBindCharDB.keys or EMPTY)
    RoleBindCharDB.keysBackupSerial = RoleBindDB.backupSerial
    RoleBindDB.layerModBackup = ns.LayerModifier()
end

function ns.HasBackup()
    return RoleBindDB.templateBackup ~= nil
end

-- Swaps the current layout and the saved one, so doing it twice comes back.
function ns.RestoreTemplate()
    local backup = RoleBindDB.templateBackup
    if not backup then
        return false
    end
    -- Roles removed since the backup was made go, as InitDB does.
    for index = #backup, 1, -1 do
        if not ns.ROLE_SET[backup[index].role] then
            table.remove(backup, index)
        end
    end
    RoleBindDB.templateBackup, RoleBindDB.template = RoleBindDB.template, backup
    -- The second layer's modifier goes with the layout it was saved with.
    local layer = RoleBindDB.layerModBackup or ns.LayerModifier()
    RoleBindDB.layerModBackup = ns.LayerModifier()
    RoleBindDB.layerMod = layer ~= "SHIFT-" and layer or nil
    if RoleBindCharDB.keysBackup and RoleBindCharDB.keysBackupSerial == RoleBindDB.backupSerial then
        RoleBindCharDB.keysBackup, RoleBindCharDB.keys = RoleBindCharDB.keys or {}, RoleBindCharDB.keysBackup
    end
    version = version + 1
    return true
end

-- Drops every difference of this character (after saving them for undo).
function ns.DropCharDiffs()
    ns.BackupTemplate()
    RoleBindCharDB.keys = {}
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
    local template = Moved(RoleBindDB.template)
    ns.BackupTemplate()
    if RoleBindCharDB.keys then
        RoleBindCharDB.keys = Moved(RoleBindCharDB.keys)
    end
    RoleBindDB.layerMod = mod ~= "SHIFT-" and mod or nil
    RoleBindDB.template = template
    version = version + 1
end
