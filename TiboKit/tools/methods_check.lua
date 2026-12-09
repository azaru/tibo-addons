-- Offline check of the game mock's widget methods (METHODS in
-- TiboRoleBind/tools/preview.lua) against the ones /tibo check recorded in
-- game (TiboKitDB.check, Check.lua), not part of the addon. Compares by
-- union: a name is seen when any recorded widget has it, in its metatable
-- (`methods`) or stored on the widget itself (`own`; an older dump has
-- none), and a name on the list seen on none fails, with its evidence.
-- Prints the dump's date and build, the widgets it could not list, the
-- names whose evidence is b or c that a metatable shows, the names seen
-- only on a widget itself with the widgets they are on (on a live one, the
-- game's own, another addon may have put the function there), and how many
-- of the names it saw. Only reads the saved variables file.
-- Usage (from the TiboKit folder, needs LuaJIT or Lua 5.1):
--   luajit tools/methods_check.lua <WTF/Account/<account>/SavedVariables/TiboKit.lua>
-- Exits 0 when every name was seen, 1 when one was not (or on an error),
-- and 77 with the reason on its last line, a skip for tools/check.sh, when
-- the file holds no /tibo check or the check listed no method.
-- License: GPL-3.0-or-later.

local SKIP = 77
local path = arg[1]
if not path then
    io.write("usage: luajit tools/methods_check.lua <path to TiboKit.lua saved variables>\n")
    os.exit(1)
end

local function Read(file)
    local handle = io.open(file)
    if not handle then
        return nil
    end
    local text = handle:read("*a")
    handle:close()
    return text
end

local function Skip(reason)
    io.write(reason, "\n")
    os.exit(SKIP)
end

-- The saved variables, run with nothing but an empty table around them.
local saved = {}
local chunk = assert(loadfile(path))
setfenv(chunk, saved)
chunk()
local check = type(saved.TiboKitDB) == "table" and saved.TiboKitDB.check
if type(check) ~= "table" then
    Skip("no /tibo check in " .. path .. ": run /tibo check in game, then /reload")
end

-- METHODS: the mock's list, from the part of preview.lua above its game API.
local preview = assert(Read("../TiboRoleBind/tools/preview.lua"), "run from the TiboKit folder")
local cut = assert(preview:find("\n-- Stand-in for the game API", 1, true), "mock marker not found in preview.lua")
arg = { [0] = "preview" } -- (the mock reads its options from `arg`; defaults)
local METHODS = assert(loadstring(preview:sub(1, cut) .. "\nreturn METHODS", "=mock"))()

local when = type(check.at) == "number" and os.date("!%Y-%m-%d %H:%M UTC", check.at) or "an unknown date"
io.write("/tibo check of ", when, ", build ", tostring(check.build), "\n")

-- Every name any recorded widget's metatable has, and why the others were
-- not listed; apart, `fields[name]`: the widgets that have it stored on
-- themselves.
local objects = type(check.objects) == "table" and check.objects or {}
local seen, listed, unlisted, fields = {}, 0, {}, {}
for _, object in ipairs(objects) do
    if type(object) == "table" and type(object.methods) == "table" then
        listed = listed + 1
        for _, name in ipairs(object.methods) do
            seen[name] = true
        end
    elseif type(object) == "table" then
        local why = object.error or object.meta ~= "table" and ("metatable " .. tostring(object.meta))
            or ("__index " .. tostring(object.index))
        unlisted[#unlisted + 1] = tostring(object.label) .. " (" .. tostring(why) .. ")"
    end
    if type(object) == "table" and type(object.own) == "table" then
        local where = tostring(object.label)
            .. (object.live and " (live: another addon may have put it there)" or "")
        for _, name in ipairs(object.own) do
            fields[name] = fields[name] or {}
            table.insert(fields[name], where)
        end
    end
end
if objects.error then
    unlisted[#unlisted + 1] = "every widget (" .. tostring(objects.error) .. ")"
end
if next(seen) == nil then
    Skip("no widget method listed in the /tibo check of " .. when .. ": "
        .. (#unlisted > 0 and table.concat(unlisted, ", ") or "no widget recorded"))
end
local names = {}
for name in pairs(METHODS) do
    names[#names + 1] = name
end
table.sort(names)
local found, missing = 0, 0
for _, name in ipairs(names) do
    if seen[name] and METHODS[name]:sub(1, 1) ~= "a" then
        io.write("in the dump: ", name, " (its evidence: ", METHODS[name], ")\n")
    end
end
for _, name in ipairs(names) do
    if not seen[name] and fields[name] then
        io.write("only stored on the widget itself, in no metatable: ", name, " on ",
            table.concat(fields[name], ", "), "\n")
    end
end
for _, name in ipairs(names) do
    if seen[name] or fields[name] then
        found = found + 1
    else
        missing = missing + 1
        io.write("FAIL: ", name, " is on no widget of the dump; its evidence: ", METHODS[name], "\n")
    end
end
-- (last, beside the count: what explains a FAIL above)
if #unlisted > 0 then
    io.write("not listed in game: ", table.concat(unlisted, ", "), "\n")
end
io.write(found, " of ", #names, " names on the mock's list seen, on ", listed, " of ", #objects, " widgets\n")
os.exit(missing > 0 and 1 or 0)
