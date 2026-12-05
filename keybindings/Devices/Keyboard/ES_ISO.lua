-- Spanish ISO keyboard layout. License: GPL-3.0-or-later.
local _, ns = ...

ns.KEYBOARDS = ns.KEYBOARDS or {}

-- Each key is { label, wowKey, width }.
--   label:  what is printed on the keycap
--   wowKey: key name WoW reports. false = unknown: WoW reports the layout
--           character for these keys and there is no official list, so the
--           name must be captured in game (calibration, stored in
--           TiboRoleBindDB.calibration[layout][label]).
--   width:  key width in units (default 1), for the on-screen diagram.
ns.KEYBOARDS.ES_ISO = {
    name = "Español (ISO)",
    rows = {
        {
            { "Esc", "ESCAPE" },
            { "F1", "F1" }, { "F2", "F2" }, { "F3", "F3" }, { "F4", "F4" },
            { "F5", "F5" }, { "F6", "F6" }, { "F7", "F7" }, { "F8", "F8" },
            { "F9", "F9" }, { "F10", "F10" }, { "F11", "F11" }, { "F12", "F12" },
        },
        {
            { "º", false },
            { "1", "1" }, { "2", "2" }, { "3", "3" }, { "4", "4" }, { "5", "5" },
            { "6", "6" }, { "7", "7" }, { "8", "8" }, { "9", "9" }, { "0", "0" },
            { "'", false }, { "¡", false },
            { "Backspace", "BACKSPACE", 2 },
        },
        {
            { "Tab", "TAB", 1.5 },
            { "Q", "Q" }, { "W", "W" }, { "E", "E" }, { "R", "R" }, { "T", "T" },
            { "Y", "Y" }, { "U", "U" }, { "I", "I" }, { "O", "O" }, { "P", "P" },
            { "`", false }, { "+", false },
            { "Enter", "ENTER", 1.5 },
        },
        {
            { "Caps", "CAPSLOCK", 1.75 },
            { "A", "A" }, { "S", "S" }, { "D", "D" }, { "F", "F" }, { "G", "G" },
            { "H", "H" }, { "J", "J" }, { "K", "K" }, { "L", "L" },
            { "Ñ", false }, { "´", false }, { "Ç", false },
            { "Enter", "ENTER", 1.25 }, -- lower half of the tall ISO Enter
        },
        {
            { "Shift", "LSHIFT", 1.25 },
            { "<", false },
            { "Z", "Z" }, { "X", "X" }, { "C", "C" }, { "V", "V" }, { "B", "B" },
            { "N", "N" }, { "M", "M" },
            { ",", false }, { ".", false }, { "-", false },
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
