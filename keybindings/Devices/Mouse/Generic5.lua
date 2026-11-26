-- Generic 5-button mouse profile. License: GPL-3.0-or-later.
-- Format: see Devices/Mouse/G502X.lua.
local _, ns = ...

ns.MICE = ns.MICE or {}

ns.MICE.GENERIC5 = {
    name = "Generic 5-button mouse",
    buttons = {
        { id = "WHEEL_UP",    label = "Wheel up",      key = "MOUSEWHEELUP",   ghub = false, short = "Wheel up",    side = "R", slot = 0, mark = { 82, 46, 16, 14, 50 }, hud = { 1, 0 }, tag = "Up" },
        { id = "WHEEL_DOWN",  label = "Wheel down",    key = "MOUSEWHEELDOWN", ghub = false, short = "Wheel down",  side = "R", slot = 3, mark = { 82, 78, 16, 14, 88 }, hud = { 1, 2 }, tag = "Dn" },
        { id = "MIDDLE",      label = "Wheel click",   key = "BUTTON3",        ghub = false, short = "Wheel click", side = "R", slot = 2, mark = { 82, 62, 16, 14, 73 }, hud = { 1, 1 }, tag = "Mid" },
        { id = "THUMB_FRONT", label = "Thumb forward", key = "BUTTON5",        ghub = false, short = "Thumb fwd",   side = "L", slot = 3, mark = { -3, 118, 9, 28 },     hud = { 0, 1 }, tag = "B5" },
        { id = "THUMB_BACK",  label = "Thumb back",    key = "BUTTON4",        ghub = false, short = "Thumb back",  side = "L", slot = 4, mark = { -3, 150, 9, 28 },     hud = { 0, 2 }, tag = "B4" },
    },
}
