-- TiboKit's slash command: /tibo <command> [arguments]. Each kit feature adds
-- its own command; /tibo alone lists them.
-- License: GPL-3.0-or-later.
local Kit = TiboKit
local L = select(2, ...).L

local commands, names = {}, {}

-- Adds `/tibo <name>`: `usage` and `help` are its line in the list (usage
-- after the name, e.g. "[0-5]"), `run(rest)` gets the rest of the line.
-- `help` may be a function that returns it, read each time the list shows:
-- the kit's own, whose texts are filled again after its files load.
function Kit.AddCommand(name, usage, help, run)
    name = name:lower()
    if not commands[name] then
        names[#names + 1] = name
        table.sort(names)
    end
    commands[name] = { usage = usage, help = help, run = run }
end

local function List()
    print(L["|cffffd100TiboKit|r commands:"])
    for _, name in ipairs(names) do
        local command = commands[name]
        local usage = command.usage and command.usage ~= "" and (" " .. command.usage) or ""
        local help = type(command.help) == "function" and command.help() or command.help
        print("  /tibo " .. name .. usage .. " - " .. help)
    end
end

-- Runs a /tibo line, e.g. Kit.RunCommand("rested 2"); other addons may call
-- it to forward their own commands.
function Kit.RunCommand(msg)
    local name, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    local command = commands[name:lower()]
    if command then
        command.run(rest)
    else
        if name ~= "" then
            print(L["TiboKit: no command \"%s\""]:format(name))
        end
        List()
    end
end

SLASH_TIBO1 = "/tibo"
SlashCmdList.TIBO = Kit.RunCommand
