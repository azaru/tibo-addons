-- Offline test of /tibo (Commands.lua), not part of the addon: the list of
-- commands, an unknown one, one an addon adds and one run through
-- Kit.RunCommand, and the kit's own in Spanish. Loads the kit against
-- TiboRoleBind's game mock (the top of TiboRoleBind/tools/preview.lua, up to
-- where it loads the addons).
-- Usage (from the TiboKit folder, needs LuaJIT or Lua 5.1):
--   luajit tools/commands_test.lua
-- License: GPL-3.0-or-later.

local file = assert(io.open("../TiboRoleBind/tools/preview.lua"), "run from the TiboKit folder")
local preview = file:read("*a")
file:close()
local cut = assert(preview:find("\n-- TiboKit first", 1, true), "mock marker not found in preview.lua")
arg = { [0] = "preview" } -- (the mock reads its options from `arg`; defaults)
assert(loadstring(preview:sub(1, cut), "=mock"))()

local failures = 0
local function Check(ok, what)
    if not ok then
        failures = failures + 1
        io.write("FAIL: ", what, "\n")
    end
end
local printed = {}
print = function(text) printed[#printed + 1] = text end
local function Load()
    local private = {} -- (the game gives every file of an addon the same private table)
    for line in io.lines("TiboKit.toc") do
        if line:match("%.lua$") then
            assert(loadfile(line))("TiboKit", private)
        end
    end
end
-- What /tibo `line` printed.
local function Run(line)
    printed = {}
    SlashCmdList.TIBO(line)
    return printed
end

Load()
Check(SLASH_TIBO1 == "/tibo", "/tibo is registered")
local got
TiboKit.AddCommand("Extra", "[n]", "an addon's own", function(rest) got = rest end)
local list = table.concat(Run(""), "\n")
Check(list:find("^|cffffd100TiboKit|r commands:") and list:find("/tibo scale [70-150] - ", 1, true)
    and list:find("/tibo extra [n] - an addon's own", 1, true), "/tibo lists the kit's commands and an addon's")
Run("extra  2 ")
Check(got == "2", "a command gets the rest of the line")
TiboKit.RunCommand("EXTRA")
Check(got == "", "Kit.RunCommand runs one, whatever its case")
Check(Run("nope")[1] == "TiboKit: no command \"nope\"" and #printed > 1, "an unknown command is named, then the list")

GetLocale = function() return "esES" end
Load()
Check(Run("nope")[1] == "TiboKit: no hay ningún comando \"nope\"", "Spanish: an unknown command is named")
Check(printed[2] == "|cffffd100TiboKit|r, comandos:", "Spanish: the list of commands")
Check(Run("scale")[1] == "TiboKit: las ventanas Tibo se dibujan al 100%", "Spanish: /tibo scale")

io.write(failures == 0 and "all command checks passed\n" or (failures .. " check(s) failed\n"))
os.exit(failures == 0 and 0 or 1)
