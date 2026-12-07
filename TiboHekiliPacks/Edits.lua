-- The player's own edits to a managed priority, as the difference between
-- the lists the addon generated (the baseline) and the lists as they are now,
-- and those edits put back on newly generated lists. No game calls here.
-- An edit names a baseline line three ways, for Apply to find it again: the
-- line itself (`base`, and `nth` when the list has several equal ones), its
-- slot (its action and which of the list's lines with that action it is,
-- "vanish#1") and how many lines with that action the list had (`count`).
--   { kind = "change", list, base, nth, slot, count, entry }  the line became `entry`
--   { kind = "remove", list, base, nth, slot, count }         the line was deleted
--   { kind = "insert", list, after, entry }                   `entry` was added after the line `after`
--                                                             ({ base, nth, slot, count }; nil: first)
--   { kind = "list", list, entries }                          a list the player added
-- License: GPL-3.0-or-later.
local _, ns = ...
local Copy = ns.Copy
local Edits = {}
ns.Edits = Edits

-- A line as text: equal lines give equal keys. An empty condition is none.
local function Key(entry)
    local keys = {}
    for key, value in pairs(entry) do
        if not (key == "criteria" and value == "") then
            keys[#keys + 1] = key
        end
    end
    table.sort(keys)
    for index, key in ipairs(keys) do
        keys[index] = key .. "=" .. tostring(entry[key])
    end
    return table.concat(keys, "\1")
end
Edits.Key = Key

-- What finds a line of `list` again, by index ({ base, nth, slot, count }),
-- and the list's lines by slot, by key (in order) and counted by action.
local function Index(list)
    local count, refs, bySlot, byKey = {}, {}, {}, {}
    for index, entry in ipairs(list) do
        local action, key = tostring(entry.action), Key(entry)
        count[action] = (count[action] or 0) + 1
        byKey[key] = byKey[key] or {}
        table.insert(byKey[key], entry)
        local slot = action .. "#" .. count[action]
        refs[index] = { base = Copy(entry), nth = #byKey[key], slot = slot, action = action }
        bySlot[slot] = entry
    end
    for _, ref in ipairs(refs) do
        ref.count, ref.action = count[ref.action], nil
    end
    return refs, bySlot, byKey, count
end

-- The lines `base` and `now` share, in order: pairs { index in base, index in now }.
local function Common(base, now)
    local a, b, n, m = {}, {}, #base, #now
    for i = 1, n do a[i] = Key(base[i]) end
    for j = 1, m do b[j] = Key(now[j]) end
    local length = {}
    for i = n + 1, 1, -1 do
        length[i] = {}
        for j = m + 1, 1, -1 do
            if i > n or j > m then
                length[i][j] = 0
            elseif a[i] == b[j] then
                length[i][j] = length[i + 1][j + 1] + 1
            else
                length[i][j] = math.max(length[i + 1][j], length[i][j + 1])
            end
        end
    end
    local pairsFound, i, j = {}, 1, 1
    while i <= n and j <= m do
        if a[i] == b[j] then
            pairsFound[#pairsFound + 1] = { i, j }
            i, j = i + 1, j + 1
        elseif length[i + 1][j] >= length[i][j + 1] then
            i = i + 1
        else
            j = j + 1
        end
    end
    return pairsFound
end

-- The edits that turn the lists `baseline` into the lists `current`.
function Edits.Diff(baseline, current)
    local edits, names = {}, {}
    for name in pairs(current) do
        names[#names + 1] = name
    end
    table.sort(names)
    for _, name in ipairs(names) do
        local base, now = baseline[name], current[name]
        if not base then
            edits[#edits + 1] = { kind = "list", list = name, entries = Copy(now) }
        else
            local ref = Index(base)
            local common = Common(base, now)
            common[#common + 1] = { #base + 1, #now + 1 }
            local i, j = 1, 1
            for _, pair in ipairs(common) do
                -- Between two shared lines: base lines i..pair[1]-1 are gone, lines j..pair[2]-1 of now are new.
                -- A new line takes the place of a gone one with its action: that line changed.
                local gone, after = {}, ref[i - 1]
                for index = i, pair[1] - 1 do
                    gone[#gone + 1] = index
                end
                for index = j, pair[2] - 1 do
                    local entry, changed = now[index], nil
                    for at, baseIndex in ipairs(gone) do
                        if base[baseIndex].action == entry.action then
                            changed = table.remove(gone, at)
                            break
                        end
                    end
                    if changed then
                        local line = ref[changed]
                        edits[#edits + 1] = { kind = "change", list = name, base = line.base, nth = line.nth, slot = line.slot,
                            count = line.count, entry = Copy(entry) }
                        after = line -- what is added next comes after this line
                    else
                        edits[#edits + 1] = { kind = "insert", list = name, after = after, entry = Copy(entry) }
                    end
                end
                for _, baseIndex in ipairs(gone) do
                    local line = ref[baseIndex]
                    edits[#edits + 1] = { kind = "remove", list = name, base = line.base, nth = line.nth, slot = line.slot,
                        count = line.count }
                end
                i, j = pair[1] + 1, pair[2] + 1
            end
        end
    end
    return edits
end

local function Replace(target, entry)
    for key in pairs(target) do
        target[key] = nil
    end
    for key, value in pairs(entry) do
        target[key] = value
    end
end

-- True when `entry` is `base` switched on or off and nothing else.
local function OnlySwitched(base, entry)
    local a, b = Copy(base), Copy(entry)
    a.enabled, b.enabled = nil, nil
    return Key(a) == Key(b) and base.enabled ~= entry.enabled
end

local function IndexOf(list, entry)
    for index, value in ipairs(list) do
        if value == entry then
            return index
        end
    end
end

-- Puts `edits` back on the newly generated `lists`, in place. A line is found
-- again as it was, or else by its slot while the list still has as many lines
-- with its action (a line Hekili added or dropped would shift the slots: then
-- it is not found). An edit goes back by itself when its line is found as the
-- player found it; when it only switched a found line on or off, or deleted
-- it; and when it added a line after a found one. Returns the others, for the
-- player to decide: { edit, reason, theirs }, with reason
--   "changed"  the line is found, but not as the player found it (`theirs`: as it is now)
--   "unsure"   the list has lines with the action, and which one was the player's cannot be told
--   "gone"     the list has no such line (or, for an added line, the one it followed is not found)
--   "exists"   the generated lists now have a list with the added list's name
function Edits.Apply(lists, edits)
    local pending, index, removed, last, first = {}, {}, {}, {}, {}
    for name, list in pairs(lists) do
        local _, bySlot, byKey, count = Index(list)
        index[name] = { bySlot = bySlot, byKey = byKey, count = count }
    end
    -- The line `ref` names in the list `name` as generated, and whether it is as it was.
    local function Find(name, ref)
        local at = index[name]
        local same = at.byKey[Key(ref.base)]
        if same and same[ref.nth] then
            return same[ref.nth], true
        end
        if at.count[tostring(ref.base.action)] == ref.count then
            return at.bySlot[ref.slot], false
        end
    end
    local function Wait(edit, name)
        local left = index[name] and index[name].count[tostring((edit.base or edit.after.base).action)]
        pending[#pending + 1] = { edit = edit, reason = (edit.kind ~= "insert" and left) and "unsure" or "gone" }
    end
    for _, edit in ipairs(edits) do
        local list = lists[edit.list]
        if edit.kind == "list" then
            if list then
                pending[#pending + 1] = { edit = edit, reason = "exists" }
            else
                lists[edit.list] = Copy(edit.entries)
            end
        elseif not index[edit.list] then
            -- The whole list is gone: a deleted line needs nothing, the others wait.
            if edit.kind ~= "remove" then
                pending[#pending + 1] = { edit = edit, reason = "gone" }
            end
        elseif edit.kind == "insert" then
            local entry = Copy(edit.entry)
            local anchor = edit.after and Find(edit.list, edit.after)
            if not edit.after then
                first[list] = (first[list] or 0) + 1
                table.insert(list, first[list], entry)
            elseif anchor then
                table.insert(list, IndexOf(list, last[anchor] or anchor) + 1, entry)
                last[anchor] = entry
            else
                Wait(edit, edit.list)
            end
        else
            local target, same = Find(edit.list, edit)
            if not target then
                -- A deleted line whose action the list no longer has needs nothing.
                if edit.kind ~= "remove" or index[edit.list].count[tostring(edit.base.action)] then
                    Wait(edit, edit.list)
                end
            elseif edit.kind == "remove" then
                removed[target] = true
            elseif same then
                Replace(target, Copy(edit.entry))
            elseif OnlySwitched(edit.base, edit.entry) then
                target.enabled = edit.entry.enabled
            else
                pending[#pending + 1] = { edit = edit, reason = "changed", theirs = Copy(target) }
            end
        end
    end
    for _, list in pairs(lists) do
        for at = #list, 1, -1 do
            if removed[list[at]] then
                table.remove(list, at)
            end
        end
    end
    return pending
end

-- The player's answer to a pending edit, on the priority's `lists`: with
-- `mine` their line wins: it replaces Hekili's where the two differ, and
-- else goes to the end of its list. Without it nothing changes. (A deleted
-- line that waits has no line to put anywhere: the player deletes it again.)
function Edits.Resolve(lists, item, mine)
    local edit = item.edit
    if not mine or edit.kind == "remove" then
        return
    end
    if edit.kind == "list" then
        lists[edit.list] = Copy(edit.entries)
        return
    end
    local list = lists[edit.list]
    if not list then
        list = {}
        lists[edit.list] = list
    end
    if item.reason == "changed" then
        local theirs = Key(item.theirs)
        for _, entry in ipairs(list) do
            if Key(entry) == theirs then
                Replace(entry, Copy(edit.entry))
                return
            end
        end
    end
    list[#list + 1] = Copy(edit.entry)
end
