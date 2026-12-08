-- Development tool, not part of the addon: runs another offline tool with
-- every Tibo window drawn in a theme, so the addons' smoke tests run the
-- classic theme's code too without a change of theirs. It wraps the global
-- loadfile: right after the kit's Theme.lua has run it calls
-- TiboKit.SetTheme(theme), and after Window.lua it counts the windows made
-- (Kit.Window, which Kit.Shell calls too) and checks each was built in that
-- theme (`look`, "dialog" in the classic one). Exits as the tool does, or 1
-- when the theme did not hold to the end, or no window was made.
-- License: GPL-3.0-or-later.
--
-- Usage, from an addon's folder (where the tool runs from), with LuaJIT:
--   luajit ../TiboKit/tools/themed.lua <dark|classic> tools/ui_smoke.lua [arguments]
-- A tool that runs itself again in new processes (TiboRoleBind's test.lua
-- without arguments) leaves those out: run each of its runs through this
-- (tools/test.lua ROGUE enUS, and so on).

local THEME, SCRIPT = arg[1], arg[2]
if not (THEME and SCRIPT) then
    io.stderr:write("usage: luajit ../TiboKit/tools/themed.lua <dark|classic> <tool.lua> [arguments]\n")
    os.exit(2)
end

local windows, wrong = 0, 0
local Load = loadfile
function loadfile(path, ...)
    local chunk, err = Load(path, ...)
    if not chunk or type(path) ~= "string" then
        return chunk, err
    end
    if path:find("TiboKit/Theme%.lua$") then
        return function(...)
            chunk(...)
            assert(TiboKit.SetTheme(THEME), "themed.lua: TiboKit has no theme " .. THEME)
        end
    elseif path:find("TiboKit/Window%.lua$") then
        return function(...)
            chunk(...)
            local Window = TiboKit.Window
            function TiboKit.Window(...)
                local frame = Window(...)
                windows = windows + 1
                if (frame.look == "dialog") ~= (THEME == "classic") then
                    wrong = wrong + 1
                end
                return frame
            end
        end
    end
    return chunk, err
end

local exit = os.exit
local function Verdict(code)
    local theme = TiboKit and TiboKit.Theme()
    local ok = theme == THEME and windows > 0 and wrong == 0
    io.stdout:write(("themed.lua: %s, %d windows made, %d not in it%s\n")
        :format(tostring(theme), windows, wrong, ok and "" or ": FAIL"))
    exit((code == nil or code == true or code == 0) and ok and 0 or 1)
end
os.exit = Verdict

local rest = {}
for index = 3, #arg do
    rest[#rest + 1] = arg[index]
end
arg = { [0] = SCRIPT, unpack(rest) }
dofile(SCRIPT)
Verdict(0)
