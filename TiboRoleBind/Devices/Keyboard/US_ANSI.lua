-- US ANSI keyboard layout. License: GPL-3.0-or-later.
-- Format: see Devices/Keyboard/ES_ISO.lua. Only letters, digits and the named
-- keys carry a WoW key name; punctuation keys are captured by calibration.
local _, ns = ...

ns.KEYBOARDS = ns.KEYBOARDS or {}

ns.KEYBOARDS.US_ANSI = {
    name = "English US (ANSI)",
    rows = {
        {
            { "Esc", "ESCAPE" },
            { "F1", "F1" }, { "F2", "F2" }, { "F3", "F3" }, { "F4", "F4" },
            { "F5", "F5" }, { "F6", "F6" }, { "F7", "F7" }, { "F8", "F8" },
            { "F9", "F9" }, { "F10", "F10" }, { "F11", "F11" }, { "F12", "F12" },
        },
        {
            { "`", false },
            { "1", "1" }, { "2", "2" }, { "3", "3" }, { "4", "4" }, { "5", "5" },
            { "6", "6" }, { "7", "7" }, { "8", "8" }, { "9", "9" }, { "0", "0" },
            { "-", false }, { "=", false },
            { "Backspace", "BACKSPACE", 2 },
        },
        {
            { "Tab", "TAB", 1.5 },
            { "Q", "Q" }, { "W", "W" }, { "E", "E" }, { "R", "R" }, { "T", "T" },
            { "Y", "Y" }, { "U", "U" }, { "I", "I" }, { "O", "O" }, { "P", "P" },
            { "[", false }, { "]", false }, { "\\", false, 1.5 },
        },
        {
            { "Caps", "CAPSLOCK", 1.75 },
            { "A", "A" }, { "S", "S" }, { "D", "D" }, { "F", "F" }, { "G", "G" },
            { "H", "H" }, { "J", "J" }, { "K", "K" }, { "L", "L" },
            { ";", false }, { "'", false },
            { "Enter", "ENTER", 2.25 },
        },
        {
            { "Shift", "LSHIFT", 2.25 },
            { "Z", "Z" }, { "X", "X" }, { "C", "C" }, { "V", "V" }, { "B", "B" },
            { "N", "N" }, { "M", "M" },
            { ",", false }, { ".", false }, { "/", false },
            { "Shift", "RSHIFT", 2.75 },
        },
        {
            { "Ctrl", "LCTRL", 1.25 }, { "Win", false, 1.25 }, { "Alt", "LALT", 1.25 },
            { "Space", "SPACE", 6.25 },
            { "Alt", "RALT", 1.25 }, { "Win", false, 1.25 }, { "Menu", false, 1.25 },
            { "Ctrl", "RCTRL", 1.25 },
        },
    },
}
