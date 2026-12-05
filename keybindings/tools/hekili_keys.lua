-- Development tool, not part of the addon: walks the priorities of the
-- installed Hekili Forever (and the rogue's PvP lists of tools/hekili_pvp.lua)
-- and reports every spell they ask for that no TiboRoleBind key casts in the
-- state the line asks for it. The addon is loaded against the game mock of
-- tools/preview.lua, as the tests do, with every spell known.
-- Usage (from the project root, needs LuaJIT or Lua 5.1):
--   luajit tools/hekili_keys.lua "<path to Interface/AddOns>"          every class
--   luajit tools/hekili_keys.lua "<path to Interface/AddOns>" ROGUE    one class
-- What it can tell: stealth (from the line's `stealthed.all` and from the
-- ability's own Stealth requirement in Hekili), combat (the `precombat` list
-- against the others) and stances or forms (any one will do). A buff a macro
-- cannot see (the Garrote a Ghostly Strike allows) is checked as "out of
-- stealth too". Spells no list asks for are not looked at.
-- License: GPL-3.0-or-later.
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local MARK = "\n-- The check" .. " itself"

local function Read(path)
    local file = assert(io.open(path))
    local text = file:read("*a")
    file:close()
    return text
end

if not HEKILI_KEYS then
    local addons = assert(arg[1], "path to Interface/AddOns"):gsub("/*$", "/")
    local interpreter = arg[-1] or "luajit"
    if not arg[2] then
        for _, class in ipairs(CLASSES) do
            os.execute(interpreter .. ' tools/hekili_keys.lua "' .. addons .. '" ' .. class)
        end
        return
    end
    -- One class: the mock, then the part of this file below the mark, as one
    -- chunk (the mock's `ns` is a local).
    HEKILI_KEYS = { addons = addons, interpreter = interpreter, class = arg[2] }
    local preview, own = Read("tools/preview.lua"), Read("tools/hekili_keys.lua")
    local mock = preview:sub(1, assert(preview:find("\nlocal L = ns.L", 1, true), "mock marker not found"))
    arg = { [0] = arg[0], ".", "enUS", HEKILI_KEYS.class, "all", "E", "G502X" }
    assert(loadstring(mock .. "\n" .. own:sub((assert(own:find(MARK, 1, true)))), "=hekili_keys"))()
    return
end

-- The check itself
local ADDONS, CLASS = HEKILI_KEYS.addons, HEKILI_KEYS.class
local data = TiboRoleBindClassData[CLASS]
local Name = CLASS:sub(1, 1) .. CLASS:sub(2):lower()
local file = assert(io.open(ADDONS .. "Hekili_" .. Name .. "/" .. Name .. ".lua"))
local source = file:read("*a")
file:close()

-- Every stance or form a candidate names exists on this character.
local forms, seen = {}, {}
for _, candidates in pairs(data.roles) do
    for _, candidate in ipairs(candidates) do
        local form = type(candidate) == "table" and candidate.form or nil
        for _, key in ipairs(type(form) == "table" and form or { form }) do
            if not seen[key] then
                seen[key] = true
                forms[#forms + 1] = data.spells[key].id
            end
        end
    end
end
GetNumShapeshiftForms = function() return #forms end
GetShapeshiftFormInfo = function(index) return nil, nil, nil, forms[index] end

-- Hekili's serialization libraries, as tools/hekili_pvp.lua loads them.
strmatch, strfind, strsub, strlen, strbyte, strchar, format, gsub, tinsert, tconcat =
    string.match, string.find, string.sub, string.len, string.byte, string.char, string.format, string.gsub,
    table.insert, table.concat
geterrorhandler = function() return print end
dofile(ADDONS .. "Hekili/Libs/LibStub/LibStub.lua")
dofile(ADDONS .. "Hekili/Libs/LibDeflate/LibDeflate.lua")
dofile(ADDONS .. "Hekili/Libs/AceSerializer-3.0/AceSerializer-3.0.lua")
local Deflate, Serializer = LibStub("LibDeflate"), LibStub("AceSerializer-3.0")

-- Hekili's name of a spell -> the class table's key: by the IDs its blocks
-- state (ability and aura), then by the name itself.
local byId = {}
for key, spell in pairs(data.spells) do
    byId[spell.id] = key
end
local blocks = {} -- name -> the text of its blocks
for name, body in source:gmatch("\n    ([%w_]+) = (%b{})") do
    blocks[name] = (blocks[name] or "") .. body
end
local function SpellKey(action)
    for id in (blocks[action] or ""):gmatch("\n        id = (%d+)") do
        if byId[tonumber(id)] then
            return byId[tonumber(id)]
        end
    end
    return data.spells[action:upper()] and action:upper() or nil
end

-- "stealth" when Hekili only lets the ability go from stealth, "buff" when
-- a buff allows it out of stealth too, nil otherwise.
local function StealthRule(action)
    local body = blocks[action] or ""
    local rule = body:match('return ([^\n]-), "requires stealth"')
    if rule then
        rule = rule:gsub("buff%.stealth%.up", ""):gsub("buff%.vanish%.up", "")
        return rule:find("buff.", 1, true) and "buff" or "stealth"
    end
    return body:find('buff = "prowl"', 1, true) and "stealth" or nil
end

local function Holds(cond, state)
    for token in (cond or ""):gmatch("[^,]+") do
        local stance = token:match("^stance:(%d+)$")
        local nostance = token:match("^nostance:(%d+)$")
        if token == "stealth" and not state.stealth or token == "nostealth" and state.stealth
            or token == "combat" and not state.combat or token == "nocombat" and state.combat
            or token == "help" or token == "dead"
            or stance and tonumber(stance) ~= state.form or nostance and tonumber(nostance) == state.form then
            return false
        end
    end
    return true
end

-- The roles with a key, with the key's label.
local keyed = {}
for _, row in ipairs(ns.Plan()) do
    if row.key and data.roles[row.entry.role] then
        keyed[#keyed + 1] = { role = row.entry.role, label = row.keyLabel or row.key }
    end
end

-- Whether the candidate's own conditions hold in `state`.
local function Applies(options, state)
    if options.solo or options.spec and options.spec ~= TiboRoleBindCharDB.spec then
        return false -- `solo` is for chaining off; `spec` for another tree
    end
    if options.form then
        local ok = false
        for _, key in ipairs(type(options.form) == "table" and options.form or { options.form }) do
            ok = ok or data.spells[key].id == forms[state.form]
        end
        if not ok then
            return false
        end
    end
    return (not options.stealth or state.stealth) and Holds(options.cond, state)
end

-- What the role's key casts in `state`: its candidates in order, as the
-- addon takes them, but a talent or a spell that needs a weapon never hides
-- the candidates after it (the character may lack it).
local function Reach(role, state)
    local reached = {}
    for _, candidate in ipairs(data.roles[role]) do
        local options = type(candidate) == "table" and candidate or { spell = candidate }
        if Applies(options, state) then
            reached[#reached + 1] = options
            if not (data.spells[options.spell].talent or options.gear) then
                break
            end
        end
    end
    return reached
end

-- The keys that cast the spell `key` in `state`, and the ones that only try
-- it before another spell.
local function Keys(key, state)
    local own, chained = {}, {}
    for _, entry in ipairs(keyed) do
        for _, options in ipairs(Reach(entry.role, state)) do
            if options.spell == key then
                own[#own + 1] = entry.label
            end
            for _, first in ipairs(type(options.first) == "table" and options.first or { options.first }) do
                if first == key then
                    chained[#chained + 1] = entry.label .. " (before " .. options.spell .. ")"
                end
            end
        end
    end
    return own, chained
end

-- The keys that list the spell for `state` behind a spell that is not a
-- talent: cast only by a character that lacks that one (another race, a
-- lower level, a replaced form).
local function Behind(key, state)
    local behind = {}
    for _, entry in ipairs(keyed) do
        local reached = Reach(entry.role, state)
        for _, candidate in ipairs(data.roles[entry.role]) do
            local options = type(candidate) == "table" and candidate or { spell = candidate }
            if options.spell == key and Applies(options, state) and reached[#reached].spell ~= key then
                behind[#behind + 1] = entry.label .. " behind " .. reached[#reached].spell
            end
        end
    end
    return behind
end

-- What the key labelled `label` casts in `state`.
local function CastOn(label, state)
    for _, entry in ipairs(keyed) do
        local first = entry.label == label and Reach(entry.role, state)[1]
        if first then
            return first.spell
        end
    end
    return "nothing"
end

-- Whether the class has a spell that needs stealth: the others' lines say nothing of it.
local hasStealth = false
for _, candidates in pairs(data.roles) do
    for _, candidate in ipairs(candidates) do
        hasStealth = hasStealth or type(candidate) == "table" and candidate.stealth or false
    end
end

-- The states a line asks for, each as the list of states of which one must
-- have a key (stances and forms, and combat where the line does not say).
local function Wanted(action, criteria, precombat)
    local stealths
    if criteria:find("!stealthed.all", 1, true) then
        stealths = { false }
    elseif criteria:find("stealthed.all", 1, true) or StealthRule(action) == "stealth" then
        stealths = { true }
    elseif StealthRule(action) == "buff" then
        stealths = { false } -- the case no macro condition tells apart
    else
        stealths = { false } -- a line of the fight that says nothing of stealth
    end
    local wanted = {}
    for _, stealth in ipairs(stealths) do
        local group = { label = (hasStealth and (stealth and "in stealth" or "out of stealth") or "")
            .. (precombat and (hasStealth and ", " or "") .. "out of combat" or "") }
        -- In stealth the character may be in combat or not; out of it, a
        -- line of the fight is in combat.
        for _, combat in ipairs(precombat and { false } or stealth and { false, true } or { true }) do
            for form = 0, #forms do
                group[#group + 1] = { stealth = stealth, combat = combat, form = form }
            end
        end
        wanted[#wanted + 1] = group
    end
    return wanted
end

local found, unknown, order, tried = {}, {}, {}, {}
local checked, skipped = 0, {} -- lines looked at; actions Hekili's file has no block for
local function Look(pack, list, entry)
    local action = entry.action
    if entry.enabled == false or not action then
        return
    elseif not blocks[action] and not data.spells[action:upper()] then
        skipped[action] = true
        return
    end
    checked = checked + 1
    local key = SpellKey(action)
    if not key then
        unknown[action] = true
        return
    end
    for _, group in ipairs(Wanted(action, entry.criteria or "", list == "precombat" or list:find("^pre_") ~= nil or list:find("_precombat$") ~= nil)) do
        local own, chained = {}, {}
        for _, state in ipairs(group) do
            local a, b = Keys(key, state)
            own, chained = #a > 0 and a or own, #b > 0 and b or chained
        end
        local what
        if #own == 0 and #chained > 0 then
            tried[action .. " on " .. chained[1]] = true
        elseif #own == 0 and Behind(key, group[1])[1] then
            what = "only without the spell before it: " .. Behind(key, group[1])[1]
        elseif #own == 0 then
            what = "NO KEY"
            -- The keys that cast it in some other state, and what they cast here.
            for _, stealth in ipairs({ true, false }) do
                for _, combat in ipairs({ true, false }) do
                    for form = 0, #forms do
                        local other = Keys(key, { stealth = stealth, combat = combat, form = form })
                        if other[1] and not what:find(other[1], 1, true) then
                            what = what .. "; " .. other[1] .. " casts " .. CastOn(other[1], group[1]) .. " there"
                        end
                    end
                end
            end
        end
        if what then
            local line = ("%-22s %-28s %s"):format(action, group.label, what)
            if not found[line] then
                found[line] = {}
                order[#order + 1] = line
            end
            found[line][pack .. " / " .. list] = true
        end
    end
end

local function Spec(name)
    for index, spec in ipairs(data.specs) do
        if name:find(spec, 1, true) then
            return index
        end
    end
end

local packs = 0
for name, text in source:gmatch('RegisterPack%(%s*"([^"]+)",%s*%d+,%s*%[%[(Hekili:.-)%]%]') do
    local ok, pack = Serializer:Deserialize(Deflate:DecompressDeflate(Deflate:DecodeForPrint(text:sub(8))))
    assert(ok, pack)
    packs = packs + 1
    TiboRoleBindCharDB.spec = Spec(name)
    for list, entries in pairs(pack.payload.lists) do
        for _, entry in ipairs(entries) do
            Look(name, list, entry)
        end
    end
end
if CLASS == "ROGUE" then
    -- The PvP lists, as tools/hekili_pvp.lua prints them: the pre-pull line first.
    for _, which in ipairs({ { "", "PvP stunlock", nil }, { " deathmark", "PvP Death Mark", 3 } }) do
        local pipe = assert(io.popen(HEKILI_KEYS.interpreter .. ' tools/hekili_pvp.lua "' .. ADDONS .. '" - list' .. which[1]))
        local index = 0
        TiboRoleBindCharDB.spec = which[3]
        for line in pipe:lines() do
            local action, criteria = line:match("^([%w_]+)\t%d\t(.*)$")
            index = index + 1
            if action then
                Look(which[2], index == 1 and "precombat" or "pvp", { action = action, criteria = criteria })
            end
        end
        pipe:close()
    end
end
TiboRoleBindCharDB.spec = nil

io.write("## ", CLASS, " (", packs, " priorities, ", checked, " lines)\n")
for _, line in ipairs(order) do
    local where = {}
    for pack in pairs(found[line]) do
        where[#where + 1] = pack
    end
    table.sort(where)
    io.write("  ", line, "   [", table.concat(where, "; "), "]\n")
end
local names = {}
for action in pairs(unknown) do
    names[#names + 1] = action
end
table.sort(names)
if #names > 0 then
    io.write("  not in TiboRoleBind's class table: ", table.concat(names, ", "), "\n")
end
names = {}
for action in pairs(skipped) do
    names[#names + 1] = action
end
table.sort(names)
if #names > 0 then
    io.write("  not spells (skipped): ", table.concat(names, ", "), "\n")
end
names = {}
for line in pairs(tried) do
    names[#names + 1] = line
end
table.sort(names)
if #names > 0 then
    io.write("  only tried before another spell (chained): ", table.concat(names, "; "), "\n")
end
if #order == 0 then
    io.write("  nothing to report\n")
end
