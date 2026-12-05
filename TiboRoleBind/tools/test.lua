-- Offline tests: loads the addon against the game mock of tools/preview.lua
-- and runs tools/test_cases.lua once per class and language.
-- Usage (from the project root, needs LuaJIT or Lua 5.1):
--   luajit tools/test.lua            every class in every language
--   luajit tools/test.lua MAGE esES  one run
-- License: GPL-3.0-or-later.
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local LOCALES = { "enUS", "esES", "frFR", "deDE" }

local function Read(path)
    local file = assert(io.open(path))
    local text = file:read("*a")
    file:close()
    return text
end

if arg[1] then
    -- One run. The mock is the part of the preview tool before its renderer;
    -- it reads the class and language from `arg`, as the preview does.
    local class, locale = arg[1], arg[2] or "enUS"
    local preview = Read("tools/preview.lua")
    local mock = preview:sub(1, assert(preview:find("\nlocal L = ns.L", 1, true), "mock marker not found"))
    arg = { [0] = arg[0], ".", locale, class, "all", "E", "G502X" }
    local chunk = assert(loadstring(mock .. "\n" .. Read("tools/test_cases.lua"), "=tests"))
    local failures = chunk(class, locale)
    os.exit(failures == 0 and 0 or 1)
end

local interpreter = arg[-1] or "luajit"
local failed = 0
for _, class in ipairs(CLASSES) do
    for _, locale in ipairs(LOCALES) do
        local result = os.execute(interpreter .. " tools/test.lua " .. class .. " " .. locale)
        if result ~= 0 and result ~= true then
            failed = failed + 1
        end
    end
end
io.write(failed == 0 and "all runs passed\n" or (failed .. " run(s) failed\n"))
os.exit(failed == 0 and 0 or 1)
