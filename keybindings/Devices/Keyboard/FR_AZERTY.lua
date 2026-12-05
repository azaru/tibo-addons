-- French AZERTY keyboard layout (ISO). License: GPL-3.0-or-later.
-- TODO: this assumes the game names a key by the character it types (the
-- physical A key reports "A"); no source found says so for any client
-- (docs/research-phase8.md, part 8). The letters sit where AZERTY prints
-- them.
-- `swap`: the default template was placed for WASD, so here its Q and Z
-- would land on the ZQSD movement keys; the default layout for this keyboard
-- uses the keys at the same physical place instead (A and W).
-- TODO: which key name the game reports for the unshifted digit row (& é " ...)
-- is not known, so those keys carry no name and wait for calibration.
-- Format: see Devices/Keyboard/ES_ISO.lua. Only letters, digits and the named
-- keys carry a WoW key name; the other keys are captured by calibration.
local _, ns = ...

ns.KEYBOARDS = ns.KEYBOARDS or {}

ns.KEYBOARDS.FR_AZERTY = {
    name = "French (AZERTY)",
    swap = { Q = "A", Z = "W" },
    rows = {
        {
            { "Esc", "ESCAPE" },
            { "F1", "F1" }, { "F2", "F2" }, { "F3", "F3" }, { "F4", "F4" },
            { "F5", "F5" }, { "F6", "F6" }, { "F7", "F7" }, { "F8", "F8" },
            { "F9", "F9" }, { "F10", "F10" }, { "F11", "F11" }, { "F12", "F12" },
        },
        {
            { "²", false }, { "&", false }, { "é", false }, { "\"", false }, { "'", false },
            { "(", false }, { "-", false }, { "è", false }, { "_", false }, { "ç", false },
            { "à", false }, { ")", false }, { "=", false },
            { "Backspace", "BACKSPACE", 2 },
        },
        {
            { "Tab", "TAB", 1.5 },
            { "A", "A" }, { "Z", "Z" }, { "E", "E" }, { "R", "R" }, { "T", "T" },
            { "Y", "Y" }, { "U", "U" }, { "I", "I" }, { "O", "O" }, { "P", "P" },
            { "^", false }, { "$", false },
            { "Enter", "ENTER", 1.5 },
        },
        {
            { "Caps", "CAPSLOCK", 1.75 },
            { "Q", "Q" }, { "S", "S" }, { "D", "D" }, { "F", "F" }, { "G", "G" },
            { "H", "H" }, { "J", "J" }, { "K", "K" }, { "L", "L" }, { "M", "M" },
            { "ù", false }, { "*", false },
            { "Enter", "ENTER", 1.25 }, -- lower half of the tall ISO Enter
        },
        {
            { "Shift", "LSHIFT", 1.25 },
            { "<", false }, { "W", "W" }, { "X", "X" }, { "C", "C" }, { "V", "V" },
            { "B", "B" }, { "N", "N" }, { ",", false }, { ";", false }, { ":", false },
            { "!", false },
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
