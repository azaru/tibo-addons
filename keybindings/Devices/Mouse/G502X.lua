-- Logitech G502 X Plus mouse profile. License: GPL-3.0-or-later.
local _, ns = ...

ns.MICE = ns.MICE or {}

-- id:    stable button id used by the template (same across mouse profiles;
--        the G6-G9 ids are older than the G HUB names below and do not match
--        them, but saved templates and export strings use them)
-- key:   key name WoW receives (nil = unused)
-- ghub:  true when the key must be assigned in G HUB; false = native
-- label: full name; short: name printed on the button's callout in the Mouse
--        tab; tag: short name printed on the overlay icon
-- side, slot: callout column ("L" / "R") and row (0 = top) in the Mouse tab.
--        Rows are chosen so the connector lines never cross.
-- mark:  { x, y, width, height [, lineY] } of the button's marker on the
--        180x272 mouse silhouette (pixels, y down; the silhouette is a top
--        view for a right-handed mouse). lineY is where the connector line
--        leaves the marker (default: its middle). Positions are approximate.
-- hud:   { column, row } of the button in the on-screen overlay's mouse group
-- Names are the ones G HUB shows on its Assignments screen for this mouse
-- (seen in a user's screenshots): "Scroll Up", "Middle Click", "Mouse Button
-- 4/5" on the drawing, and G5, G7, G8, G10, G11 in its key list. Places
-- follow the same drawing.
-- The lower button behind the wheel is "Profile cycling (Button G9)" in
-- Logitech's setup guide and has G9 printed on it; the upper one switches
-- the wheel mode and cannot be assigned (docs/research-phase8.md, part 8).
-- TODO: that guide numbers the other buttons differently from the G HUB
-- screenshots (G6 at the thumb, G7/G8 by the left click, no number for the
-- tilts); G HUB's own name for this button was not seen.
ns.MICE.G502X = {
    name = "Logitech G502 X Plus",
    software = "G HUB",
    buttons = {
        { id = "WHEEL_UP",    label = "Scroll Up",                     key = "MOUSEWHEELUP",   ghub = false, short = "Scroll Up",      side = "R", slot = 0, mark = { 82, 46, 16, 14, 50 },  hud = { 3, 0 }, tag = "Up" },
        { id = "WHEEL_DOWN",  label = "Scroll Down",                   key = "MOUSEWHEELDOWN", ghub = false, short = "Scroll Down",    side = "R", slot = 3, mark = { 82, 78, 16, 14, 88 },  hud = { 3, 2 }, tag = "Dn" },
        { id = "MIDDLE",      label = "Middle Click",                  key = "BUTTON3",        ghub = false, short = "Middle Click",   side = "R", slot = 2, mark = { 82, 62, 16, 14, 73 },  hud = { 3, 1 }, tag = "Mid" },
        { id = "THUMB_FRONT", label = "Mouse Button 5, thumb forward", key = "BUTTON5",        ghub = false, short = "Mouse Button 5", side = "L", slot = 4, mark = { -3, 118, 9, 28 },      hud = { 0, 1 }, tag = "M5" },
        { id = "THUMB_BACK",  label = "Mouse Button 4, thumb back",    key = "BUTTON4",        ghub = false, short = "Mouse Button 4", side = "L", slot = 5, mark = { -3, 150, 9, 28 },      hud = { 0, 2 }, tag = "M4" },
        { id = "G6",          label = "G5, far end of the thumb",      key = "F10",            ghub = true,  short = "G5",             side = "L", slot = 3, mark = { -3, 94, 9, 20 },       hud = { 0, 0 }, tag = "G5" },
        { id = "G7",          label = "G11, by left click (near)",     key = "F11",            ghub = true,  short = "G11",            side = "L", slot = 2, mark = { 22, 68, 10, 22 },      hud = { 1, 1 }, tag = "G11" },
        { id = "G8",          label = "G10, by left click (far)",      key = "F12",            ghub = true,  short = "G10",            side = "L", slot = 0, mark = { 22, 38, 10, 22 },      hud = { 1, 0 }, tag = "G10" },
        { id = "TILT_LEFT",   label = "G7, wheel tilt left",           key = "F8",             ghub = true,  short = "G7",             side = "L", slot = 1, mark = { 68, 59, 10, 10 },      hud = { 2, 1 }, tag = "G7" },
        { id = "TILT_RIGHT",  label = "G8, wheel tilt right",          key = "F9",             ghub = true,  short = "G8",             side = "R", slot = 1, mark = { 102, 59, 10, 10 },     hud = { 4, 1 }, tag = "G8" },
        { id = "G9",          label = "G9, behind the wheel (lower)",  key = "F7",             ghub = true,  short = "G9",             side = "R", slot = 4, mark = { 84, 100, 12, 10 },     hud = { 3, 3 }, tag = "G9" },
    },
}
