-- German QWERTZ keyboard layout (ISO). License: GPL-3.0-or-later.
-- TODO: this assumes the game names a key by the character it types; no
-- source found says so for any client (docs/research-phase8.md, part 8).
-- `swap`: Y and Z trade places against QWERTY, so the default layout for
-- this keyboard uses Y where the template says Z (the key under the hand).
-- Format: see Devices/Keyboard/ES_ISO.lua. Only letters, digits and the named
-- keys carry a WoW key name; the other keys are captured by calibration.
local _, ns = ...

ns.KEYBOARDS = ns.KEYBOARDS or {}

ns.KEYBOARDS.DE_QWERTZ = {
    name = "German (QWERTZ)",
    swap = { Z = "Y" },
    rows = {
        {
            { "Esc", "ESCAPE" },
            { "F1", "F1" }, { "F2", "F2" }, { "F3", "F3" }, { "F4", "F4" },
            { "F5", "F5" }, { "F6", "F6" }, { "F7", "F7" }, { "F8", "F8" },
            { "F9", "F9" }, { "F10", "F10" }, { "F11", "F11" }, { "F12", "F12" },
        },
        {
            { "^", false }, { "1", "1" }, { "2", "2" }, { "3", "3" }, { "4", "4" },
            { "5", "5" }, { "6", "6" }, { "7", "7" }, { "8", "8" }, { "9", "9" },
            { "0", "0" }, { "ß", false }, { "´", false },
            { "Backspace", "BACKSPACE", 2 },
        },
        {
            { "Tab", "TAB", 1.5 },
            { "Q", "Q" }, { "W", "W" }, { "E", "E" }, { "R", "R" }, { "T", "T" },
            { "Z", "Z" }, { "U", "U" }, { "I", "I" }, { "O", "O" }, { "P", "P" },
            { "Ü", false }, { "+", false },
            { "Enter", "ENTER", 1.5 },
        },
        {
            { "Caps", "CAPSLOCK", 1.75 },
            { "A", "A" }, { "S", "S" }, { "D", "D" }, { "F", "F" }, { "G", "G" },
            { "H", "H" }, { "J", "J" }, { "K", "K" }, { "L", "L" }, { "Ö", false },
            { "Ä", false }, { "#", false },
            { "Enter", "ENTER", 1.25 }, -- lower half of the tall ISO Enter
        },
        {
            { "Shift", "LSHIFT", 1.25 },
            { "<", false }, { "Y", "Y" }, { "X", "X" }, { "C", "C" }, { "V", "V" },
            { "B", "B" }, { "N", "N" }, { "M", "M" }, { ",", false }, { ".", false },
            { "-", false },
            { "Shift", "RSHIFT", 2.75 },
        },
        {
            { "Ctrl", "LCTRL", 1.25 }, { "Win", false, 1.25 }, { "Alt", "LALT", 1.25 },
            { "Space", "SPACE", 6.25 },
            { "AltGr", "RALT", 1.25 }, { "Win", false, 1.25 }, { "Menu", false, 1.25 },
            { "Ctrl", "RCTRL", 1.25 },
        },
    },
}
