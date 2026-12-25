-- Offline test of TiboKit's window shell (Window.lua), not part of the addon:
-- how a window fits the screen (Kit.FitScale, frame:Fit(), the docked side
-- panel and where it docks), the player's scale (Kit.SetWindowScale, /tibo
-- scale), the saved place of a window, adopting an addon's old place and
-- scale, and all of it before TiboKitDB exists; and what Escape, Enter, a
-- click elsewhere and a fight starting do to a typed value (Kit.ValueBox).
-- The header's title cut before the header's controls (Kit.TitleBefore), and
-- the text window's scroll and focus (Kit.TextWindow). A resizable window
-- (`resize`): its automatic size (`auto`) on three screens and at other
-- scales, its size shrinking before its scale, its side panel counted, a
-- saved size restored and kept within its bounds without being overwritten,
-- and its grip: a click that saves nothing, a drag laid out once a frame
-- with the scale held, its size and place saved, a double click forgetting
-- the size; a window without `resize` as it was. Without `auto`: its base
-- size on any screen, a drag on both axes saved and reopened at (made again
-- too), its title and status line following (a line its addon narrowed
-- kept until the width changes), its minimum, a double click back to the
-- base; `auto` on one axis; a base changed by its content
-- (SetBaseSize); a drag with the side panel shown; the text window
-- following a drag.
-- Loads the kit against TiboRoleBind's game mock (the top of
-- TiboRoleBind/tools/preview.lua, up to where it loads the addons).
-- Usage (from the TiboKit folder, needs LuaJIT or Lua 5.1):
--   luajit tools/shell_test.lua
-- License: GPL-3.0-or-later.

local function Read(path)
    local file = io.open(path)
    if not file then
        return nil
    end
    local text = file:read("*a")
    file:close()
    return text
end

-- The mock: everything in preview.lua before it loads TiboKit and TiboRoleBind.
local preview = assert(Read("../TiboRoleBind/tools/preview.lua"), "run from the TiboKit folder")
local cut = assert(preview:find("\n-- TiboKit first", 1, true), "mock marker not found in preview.lua")
arg = { [0] = "preview" } -- (the mock reads its options from `arg`; defaults)
assert(loadstring(preview:sub(1, cut), "=mock"))()

local failures, checks = 0, 0
local function Check(ok, what)
    checks = checks + 1
    if not ok then
        failures = failures + 1
        io.write("FAIL: ", what, "\n")
    end
end
local function Near(a, b)
    return type(a) == "number" and math.abs(a - b) < 1e-6
end

-- What the mock leaves out ------------------------------------------------------

-- Frames run their scripts as the game does: OnShow and OnHide as they show
-- and hide, OnSizeChanged as their size changes, a hook after the script it
-- hooks. GetPoint answers the first point set; SetClampedToScreen is kept.
-- A frame's edges come from its points, size and scale (Rect), in its own
-- scale as the game answers them, and so does the height of one sized by its
-- points. An edit box takes and lets go of the
-- focus, running OnEditFocusGained and OnEditFocusLost.
local made = {}
local MockCreateFrame = CreateFrame
local function Script(frame, name, ...)
    local run = frame._scripts[name]
    if run then
        run(frame, ...)
    end
end

-- Where `frame` is on the screen, in UIParent's units: left, bottom, right,
-- top, from its points (to UIParent or to another frame), its size and its
-- scale. Nil without a point, or anchored to a frame without one. Not
-- clamped to the screen.
local function Side(point, low, high) -- 0, 1, or 0.5 for the middle
    return point:find(low) and 0 or point:find(high) and 1 or 0.5
end
local function Rect(frame)
    if frame == UIParent then
        return 0, 0, UIParent._w, UIParent._h
    end
    if #frame._points == 0 then
        return nil
    end
    local scale, xs, ys = frame:GetEffectiveScale(), {}, {}
    for _, p in ipairs(frame._points) do
        local left, bottom, right, top = Rect(p.rel or UIParent)
        if not left then
            return nil
        end
        xs[Side(p.point, "LEFT", "RIGHT")] = left + (right - left) * Side(p.relPoint, "LEFT", "RIGHT") + p.x * scale
        ys[Side(p.point, "BOTTOM", "TOP")] = bottom + (top - bottom) * Side(p.relPoint, "BOTTOM", "TOP") + p.y * scale
    end
    local function Span(at, size)
        if at[0] and at[1] then
            return at[0], at[1]
        end
        local low = at[0] or at[1] and at[1] - size or at[0.5] - size / 2
        return low, low + size
    end
    local left, right = Span(xs, (frame._w or 0) * scale)
    local bottom, top = Span(ys, (frame._h or 0) * scale)
    return left, bottom, right, top
end
local function Edge(index)
    return function(self)
        local edge = (select(index, Rect(self)))
        return edge and edge / self:GetEffectiveScale()
    end
end

function CreateFrame(kind, name, parent, template)
    local frame = MockCreateFrame(kind, name, parent, template)
    made[#made + 1] = frame
    function frame:HookScript(script, hook)
        local run = self._scripts[script]
        self._scripts[script] = run and function(...)
            run(...)
            hook(...)
        end or hook
    end
    frame.GetLeft, frame.GetBottom, frame.GetRight, frame.GetTop = Edge(1), Edge(2), Edge(3), Edge(4)
    function frame:GetHeight()
        if self._h then
            return self._h
        end
        local _, bottom, _, top = Rect(self)
        return bottom and (top - bottom) / self:GetEffectiveScale()
    end
    if kind == "EditBox" then
        function frame:HasFocus() return self._focus or false end
        function frame:SetFocus()
            if not self._focus then
                self._focus = true
                Script(self, "OnEditFocusGained")
            end
        end
        function frame:ClearFocus()
            if self._focus then
                self._focus = false
                Script(self, "OnEditFocusLost")
            end
        end
    end
    function frame:Show()
        if not self._shown then
            self._shown = true
            Script(self, "OnShow")
        end
    end
    function frame:Hide()
        if self._shown then
            self._shown = false
            Script(self, "OnHide")
        end
    end
    local function Resize(self, width, height)
        if width ~= self._w or height ~= self._h then
            self._w, self._h = width, height
            Script(self, "OnSizeChanged", width, height)
        end
    end
    function frame:SetSize(width, height) Resize(self, width, height) end
    function frame:SetWidth(width) Resize(self, width, self._h) end
    function frame:SetHeight(height) Resize(self, self._w, height) end
    function frame:GetPoint()
        local p = self._points[1]
        if p then
            return p.point, p.rel, p.relPoint, p.x, p.y
        end
    end
    function frame:GetNumPoints() return #self._points end
    -- (resizing: what was asked of the game; the test sizes the frame itself)
    function frame:SetResizable(on) self._resizable = on end
    function frame:SetResizeBounds(...) self._bounds = { ... } end
    function frame:StartSizing(corner) self._sizingFrom = corner end
    function frame:StopMovingOrSizing() self._sizingFrom = nil end
    function frame:SetClampedToScreen(on) self._clamped = on end
    function frame:SetFrameStrata(strata) self._strata = strata end
    -- (its textures, to find the status bar's)
    local CreateTexture = frame.CreateTexture
    frame._textures = {}
    function frame:CreateTexture(...)
        local texture = CreateTexture(self, ...)
        self._textures[#self._textures + 1] = texture
        return texture
    end
    return frame
end

local printed = {}
print = function(...)
    local parts = {}
    for index = 1, select("#", ...) do
        parts[index] = tostring((select(index, ...)))
    end
    printed[#printed + 1] = table.concat(parts, " ")
end

local function Fire(event, arg1)
    for _, frame in ipairs(made) do
        if frame._scripts.OnEvent then
            frame._scripts.OnEvent(frame, event, arg1)
        end
    end
end

-- The kit, as the game loads it -------------------------------------------------

TiboKitDB = nil
local kitNs = {} -- (the game gives every file of an addon the same private table)
for line in io.lines("TiboKit.toc") do
    if line:match("%.lua$") then
        assert(loadfile(line))("TiboKit", kitNs)
    end
end
local Kit = TiboKit
local ICON = "Interface\\Icons\\Spell_Nature_Sleep"
local function Shell(name, width, height, more)
    local options = { width = width, height = height, title = name, icon = ICON }
    for key, value in pairs(more or {}) do
        options[key] = value
    end
    return Kit.Shell(name, options)
end

-- Kit.FitScale -----------------------------------------------------------------

-- { width, height, screenWidth, screenHeight, wanted, expected, what }
local FITS = {
    { 960, 680, 1366, 768, 1, 1, "the largest window on the mock's screen" },
    { 400, 300, 1366, 768, 1, 1, "fits: as wanted" },
    { 1400, 300, 1366, 768, 1, (1366 - 40) / 1400, "too wide" },
    { 400, 800, 1366, 768, 1, (768 - 40) / 800, "too tall" },
    { 400, 300, 1366, 768, 0.7, 0.7, "wanted below the room" },
    { 400, 300, 1366, 768, 1.5, 1.5, "wanted above 1, with room for it" },
    { 960, 680, 1366, 768, 1.5, (768 - 40) / 680, "wanted above the room" },
    { 3000, 300, 1366, 768, 1, 0.5, "never under 0.5" },
    { 960, 680, 800, 600, 1, (800 - 40) / 960, "a small screen" },
}
for _, case in ipairs(FITS) do
    local got = Kit.FitScale(case[1], case[2], case[3], case[4], case[5])
    Check(Near(got, case[6]), "FitScale, " .. case[7] .. ": " .. tostring(got) .. ", expected " .. case[6])
end
Check(Kit.MARGIN == 20 and Kit.HEADER == 52 and Kit.FOOTER == 28, "the shared measures")

-- Before TiboKitDB exists ------------------------------------------------------

Check(Kit.WindowScale() == 1, "no saved data: 100%")
Check(Kit.SetWindowScale(120) == false and TiboKitDB == nil, "no saved data: the scale is not set")
Check(Kit.AdoptPlace("TiboKitTestEarly", { "TOP", "TOP", 0, -50 }) == false and TiboKitDB == nil,
    "no saved data: no place adopted")
Check(Kit.AdoptScale(120) == false and TiboKitDB == nil, "no saved data: no scale adopted")
local early = Shell("TiboKitTestEarly", 400, 300)
local late = Shell("TiboKitTestLate", 400, 300)
local lateDefault = Shell("TiboKitTestLateDefault", 400, 300, { place = { "TOP", "TOP", 0, -60 } })
Check(#lateDefault._points == 1 and lateDefault._points[1].point == "TOP" and lateDefault._points[1].y == -60,
    "no saved data: a window opens at its default place")
early:Show()
Check(Near(early:GetScale(), 1), "no saved data: shown at 1")
early._scripts.OnDragStart(early)
early:ClearAllPoints()
early:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 10, 700)
early._scripts.OnDragStop(early)
Check(TiboKitDB == nil, "no saved data: a drag saves nothing and raises nothing")
local count = #printed
SlashCmdList.TIBO("scale")
Check(printed[count + 1] == "TiboKit: Tibo windows are drawn at 100%", "no saved data: /tibo scale reads 100%")
SlashCmdList.TIBO("scale 120")
Check(printed[count + 2] and printed[count + 2]:find("/tibo scale <70-150>", 1, true) ~= nil,
    "no saved data: /tibo scale 120 is refused")
early:Hide()

-- The login: the game has read TiboKitDB (none saved), the kit makes it.
Fire("ADDON_LOADED", "TiboKit")
Check(TiboKitDB == nil, "none saved: no TiboKitDB at ADDON_LOADED")
-- An addon adopting its old data between ADDON_LOADED and PLAYER_LOGIN.
Check(Kit.AdoptPlace("TiboKitTestLoaded", { "TOP", "TOP", 0, -40 }) == true and type(TiboKitDB) == "table",
    "after ADDON_LOADED a place is adopted, TiboKitDB made")
Check(Kit.AdoptScale(110) == true and TiboKitDB.scale == 110, "after ADDON_LOADED a scale is adopted")
local kitDB = TiboKitDB
Fire("PLAYER_LOGIN")
Check(TiboKitDB == kitDB and TiboKitDB.scale == 110 and TiboKitDB.windows.TiboKitTestLoaded[1] == "TOP",
    "the login keeps what was adopted")
Kit.SetWindowScale(100)
TiboKitDB.windows = { TiboKitTestLate = { "TOPLEFT", "BOTTOMLEFT", 30, 600 },
    TiboKitTestLateDefault = { "RIGHT", "RIGHT", -20, 0 } }
lateDefault:Show()
p = lateDefault._points[1]
Check(#lateDefault._points == 1 and p.point == "RIGHT" and p.relPoint == "RIGHT" and p.x == -20,
    "a place saved after the window was made wins over its default when it first shows")
lateDefault:Hide()
late:Show()
local p = late._points[1]
Check(#late._points == 1 and p.point == "TOPLEFT" and p.rel == UIParent and p.relPoint == "BOTTOMLEFT" and p.x == 30
    and p.y == 600, "a window made before TiboKitDB takes its place when it first shows")
late:Hide()

-- A shell --------------------------------------------------------------------

local shell = Shell("TiboKitTestShell", 960, 680, { status = true, strata = "HIGH" })
Check(not shell:IsShown(), "a shell starts hidden")
Check(shell._strata == "HIGH", "a shell takes its strata")
Check(shell._clamped == true, "a window is clamped to the screen")
Check(shell.title and shell.title._text == "TiboKitTestShell", "frame.title is the header's text")
Check(shell.close and shell.close._scripts.OnClick ~= nil, "frame.close")
Check(shell.statusDot and shell.statusNotice and shell.statusLine and shell.statusLine._w == 960 - 64,
    "the status bar, its line as wide as the window")
-- The status bar's height: its fill from 1 up, its rule at the top.
local function StatusHeight(frame)
    local fill, rule
    for _, texture in ipairs(frame._textures) do
        local point = texture._points[1]
        if point and point.point == "BOTTOMLEFT" and point.x == 1 then
            if point.y == 1 then
                fill = texture._h + 1
            else
                rule = point.y
            end
        end
    end
    return fill == rule and fill or nil
end
Check(StatusHeight(shell) == Kit.FOOTER and shell.statusLine._nowrap == true, "status = true: one line, cut")
local tallBar = Shell("TiboKitTestTallBar", 700, 400, { status = "tall" })
Check(Kit.FOOTER_TALL == 40 and StatusHeight(tallBar) == Kit.FOOTER_TALL and tallBar.statusLine._w == 700 - 64
    and tallBar.statusLine._nowrap == false and tallBar.statusDot and tallBar.statusNotice,
    "status = \"tall\": two lines, wrapping")
local bare = CreateFrame("Frame", nil, UIParent)
bare:SetSize(500, 200)
local _, line = Kit.StatusBar(bare, 40, true)
Check(StatusHeight(bare) == 40 and line._w == 500 - 64 and line._nowrap == false, "Kit.StatusBar with wrap")
local other = Shell("TiboKitTestOtherBar", 400, 300, { status = "yes" })
Check(other.statusLine == nil and StatusHeight(other) == nil, "any other status: no bar")
local plain = Shell("TiboKitTestPlain", 400, 300)
Check(plain._strata == "MEDIUM" and plain.statusLine == nil, "default strata, no status bar unless asked")
plain:Show()
plain.close._scripts.OnClick(plain.close, "LeftButton")
Check(not plain:IsShown(), "the close button hides the window")
local closed = false
local custom = Shell("TiboKitTestCustom", 400, 300, { onClose = function() closed = true end })
custom.close._scripts.OnClick(custom.close, "LeftButton")
Check(closed, "the close button runs onClose")
shell:Show()
Check(Near(shell:GetScale(), 1), "960 x 680 on the mock's 1366 x 768: 1")

-- A smaller screen.
UIParent._w, UIParent._h = 800, 600
shell:Hide()
shell:Show()
Check(Near(shell:GetScale(), (800 - 40) / 960), "a smaller screen: it shrinks as it shows")
local tall = Shell("TiboKitTestTall", 600, 680)
tall:Show()
Check(Near(tall:GetScale(), (600 - 40) / 680), "too tall for the screen")
tall:SetHeight(400)
Check(Near(tall:GetScale(), 1), "fitted again when its height changes")
-- A window that sets its size again as it is scaled (the game may answer
-- that way) does not loop.
local SetScale = tall.SetScale
local scaled = 0
function tall:SetScale(scale)
    scaled = scaled + 1
    SetScale(self, scale)
    self:SetHeight(self._h + 100)
end
tall:SetHeight(700)
Check(scaled == 1 and Near(tall:GetScale(), (600 - 40) / 700), "no loop when scaling changes its size")
tall.SetScale = SetScale
tall:Hide()

-- The screen changes while it is open.
UIParent._w, UIParent._h = 1366, 768
Fire("UI_SCALE_CHANGED")
Check(Near(shell:GetScale(), 1), "UI_SCALE_CHANGED fits it again")
UIParent._w, UIParent._h = 1024, 600
Fire("DISPLAY_SIZE_CHANGED")
Check(Near(shell:GetScale(), (600 - 40) / 680), "DISPLAY_SIZE_CHANGED fits it again")
shell:Hide()

-- The side panel: counted while it is shown.
UIParent._w, UIParent._h = 800, 600
local main = Shell("TiboKitTestMain", 600, 400)
local panel = Kit.SidePanel(main, 300, "Settings", ICON, Kit.HEADER)
main:Show()
Check(Near(main:GetScale(), 1), "the panel hidden: it fits")
panel:Dock()
panel:Show()
Check(Near(main:GetScale(), (800 - 40) / 904), "the panel shown: counted, with its gap")
panel:Hide()
Check(Near(main:GetScale(), 1), "the panel hidden again: not counted")
panel.close._scripts.OnClick(panel.close, "LeftButton")
Check(not panel:IsShown(), "the panel's close button hides it without onClose")
-- A caller that sets the panel's own OnShow and docks there.
panel:SetScript("OnShow", function(self) self:Dock() end)
panel:Show()
Check(Near(main:GetScale(), (800 - 40) / 904), "docking from the caller's OnShow counts the panel")
panel:Hide()
main:Hide()
UIParent._w, UIParent._h = 1366, 768

-- The player's scale -----------------------------------------------------------

local big = Shell("TiboKitTestBig", 400, 300)
big:Show()
Check(Kit.SetWindowScale(50) == true and TiboKitDB.scale == 70 and Near(Kit.WindowScale(), 0.7),
    "a scale under 70 is kept at 70")
Check(Near(big:GetScale(), 0.7), "a shown window is fitted again at the new scale")
Check(Kit.SetWindowScale(200) and TiboKitDB.scale == 150 and Near(big:GetScale(), 1.5), "over 150 is kept at 150")
Check(Kit.SetWindowScale(100) and TiboKitDB.scale == nil and Near(big:GetScale(), 1), "100 is stored as none")
Check(Kit.SetWindowScale("abc") == false and TiboKitDB.scale == nil, "not a number: refused")
count = #printed
SlashCmdList.TIBO("scale")
Check(printed[count + 1] == "TiboKit: Tibo windows are drawn at 100%", "/tibo scale reads the scale")
SlashCmdList.TIBO("scale 125")
Check(TiboKitDB.scale == 125 and printed[count + 2] == "TiboKit: Tibo windows are drawn at 125%"
    and Near(big:GetScale(), 1.25), "/tibo scale 125 sets it")
SlashCmdList.TIBO("scale big")
Check(TiboKitDB.scale == 125 and printed[count + 3]:find("/tibo scale <70-150>", 1, true) ~= nil,
    "/tibo scale with no number is refused")
count = #printed
SlashCmdList.TIBO("")
local listed = false
for index = count + 1, #printed do
    listed = listed or printed[index]:find("/tibo scale [70-150]", 1, true) ~= nil
end
Check(listed, "/tibo lists scale")
Kit.SetWindowScale(100)
big:Hide()

-- The saved place --------------------------------------------------------------

local moved = Shell("TiboKitTestMoved", 400, 300)
moved:Show()
moved._scripts.OnDragStart(moved)
moved:ClearAllPoints()
moved:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 120, 650)
moved._scripts.OnDragStop(moved)
local at = TiboKitDB.windows.TiboKitTestMoved
Check(at and at[1] == "TOPLEFT" and at[2] == "BOTTOMLEFT" and at[3] == 120 and at[4] == 650, "a drag saves the place")
-- A caller's own OnDragStop that stops moving still saves it.
moved:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
moved:ClearAllPoints()
moved:SetPoint("TOP", UIParent, "TOP", 0, -80)
moved._scripts.OnDragStop(moved)
at = TiboKitDB.windows.TiboKitTestMoved
Check(at and at[1] == "TOP" and at[2] == "TOP" and at[3] == 0 and at[4] == -80, "a caller's OnDragStop saves it too")
moved:Hide()
local again = Shell("TiboKitTestMoved", 400, 300)
p = again._points[1]
Check(#again._points == 1 and p.point == "TOP" and p.rel == UIParent and p.relPoint == "TOP" and p.y == -80,
    "the window opens where it was left")
TiboKitDB.windows.TiboKitTestBad = { "TOP", 5, 0, "far" }
local bad = Shell("TiboKitTestBad", 400, 300)
Check(#bad._points == 1 and bad._points[1].point == "CENTER", "a malformed place is ignored")
TiboKitDB.windows = "lost"
local lost = Shell("TiboKitTestLost", 400, 300)
Check(lost._points[1].point == "CENTER", "a malformed list of places is ignored")
lost:Show()
lost:ClearAllPoints()
lost:SetPoint("LEFT", UIParent, "LEFT", 40, 0)
lost._scripts.OnDragStop(lost)
Check(type(TiboKitDB.windows) == "table" and TiboKitDB.windows.TiboKitTestLost[1] == "LEFT",
    "a drag saves over a malformed list")
lost:Hide()

-- The place on the screen holds whatever the scale: a frame's offsets are in
-- its own scale, so the screen sees them times its scale.
local function OnScreen(frame)
    local point, scale = frame._points[1], frame:GetScale()
    return point.x * scale, point.y * scale
end
local held = Shell("TiboKitTestHeld", 400, 300)
held:Show()
held._scripts.OnDragStart(held)
held:ClearAllPoints()
held:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 120, 650)
held._scripts.OnDragStop(held)
Kit.SetWindowScale(80)
local x, y = OnScreen(held)
Check(Near(held:GetScale(), 0.8) and Near(x, 120) and Near(y, 650) and #held._points == 1
    and held._points[1].point == "TOPLEFT" and held._points[1].relPoint == "BOTTOMLEFT",
    "a new scale keeps a dragged window where it is on the screen")
Kit.SetWindowScale(100)
x, y = OnScreen(held)
Check(Near(held:GetScale(), 1) and Near(x, 120) and Near(y, 650), "and so does going back to 100%")
UIParent._w, UIParent._h = 400, 300
Fire("DISPLAY_SIZE_CHANGED")
x, y = OnScreen(held)
Check(Near(held:GetScale(), (300 - 40) / 300) and Near(x, 120) and Near(y, 650),
    "a smaller screen keeps it where it is too")
-- Saved at one scale, opened at another.
local small = held:GetScale()
held._scripts.OnDragStart(held)
held:ClearAllPoints()
held:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 100, 200)
held._scripts.OnDragStop(held)
at = TiboKitDB.windows.TiboKitTestHeld
Check(at and Near(at[3], 100 * small) and Near(at[4], 200 * small), "the place is saved in the screen's units")
held:Hide()
UIParent._w, UIParent._h = 1366, 768
Fire("DISPLAY_SIZE_CHANGED")
Kit.SetWindowScale(125)
local reopened = Shell("TiboKitTestHeld", 400, 300)
reopened:Show()
x, y = OnScreen(reopened)
Check(Near(reopened:GetScale(), 1.25) and Near(x, 100 * small) and Near(y, 200 * small),
    "a place saved at one scale opens at the same spot at another")
reopened:Hide()
-- Anchoring other than one point to UIParent is left alone.
local two = Shell("TiboKitTestTwo", 400, 300)
two:ClearAllPoints()
two:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 10, -10)
two:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -10, 10)
local beside = Shell("TiboKitTestBeside", 400, 300)
beside:ClearAllPoints()
beside:SetPoint("LEFT", two, "RIGHT", 8, 0)
Kit.SetWindowScale(90)
Check(#two._points == 2 and two._points[1].x == 10 and two._points[2].x == -10 and beside._points[1].x == 8
    and beside._points[1].rel == two, "a window held otherwise keeps its anchors")
Kit.SetWindowScale(100)

-- A default place: where a window opens until the player drags it.
local default = Shell("TiboKitTestDefault", 400, 300, { place = { "TOP", "TOP", -150, -120 } })
p = default._points[1]
Check(#default._points == 1 and p.point == "TOP" and p.rel == UIParent and p.relPoint == "TOP" and p.x == -150
    and p.y == -120, "nothing saved: the default place")
Kit.SetWindowScale(125)
local defaultScaled = Shell("TiboKitTestDefaultScaled", 400, 300, { place = { "TOP", "TOP", -150, -120 } })
x, y = OnScreen(defaultScaled)
Check(Near(defaultScaled:GetScale(), 1.25) and Near(x, -150) and Near(y, -120),
    "the default place is in the screen's units")
Kit.SetWindowScale(100)
TiboKitDB.windows.TiboKitTestDefaultSaved = { "LEFT", "LEFT", 40, 0 }
local defaultSaved = Shell("TiboKitTestDefaultSaved", 400, 300, { place = { "TOP", "TOP", -150, -120 } })
p = defaultSaved._points[1]
Check(#defaultSaved._points == 1 and p.point == "LEFT" and p.x == 40, "a saved place wins over the default")
local defaultBad = Shell("TiboKitTestDefaultBad", 400, 300, { place = { "TOP", "TOP", "left", -120 } })
Check(#defaultBad._points == 1 and defaultBad._points[1].point == "CENTER", "a malformed default place is ignored")
local direct = Kit.Window("TiboKitTestDirect", 400, 300, { "BOTTOM", "BOTTOM", 0, 90 })
Check(direct._points[1].point == "BOTTOM" and direct._points[1].y == 90, "Kit.Window takes the default place too")

-- Adopting an addon's old place and scale ---------------------------------------

Check(Kit.AdoptPlace("TiboKitTestAdopt", { "TOP", "TOP", -150, -120 }) == true, "a place is adopted when none is kept")
at = TiboKitDB.windows.TiboKitTestAdopt
Check(at and at[1] == "TOP" and at[3] == -150 and at[4] == -120, "the adopted place")
Check(Kit.AdoptPlace("TiboKitTestAdopt", { "LEFT", "LEFT", 0, 0 }) == false and TiboKitDB.windows.TiboKitTestAdopt[1]
    == "TOP", "not over a kept one")
Check(Kit.AdoptPlace("TiboKitTestOther", { "LEFT", "LEFT", "x", 0 }) == false
    and TiboKitDB.windows.TiboKitTestOther == nil, "a malformed place is not adopted")
local adopted = Shell("TiboKitTestAdopt", 400, 300)
Check(adopted._points[1].point == "TOP" and adopted._points[1].x == -150, "an adopted place is where it opens")
Check(Kit.AdoptScale(120) == true and TiboKitDB.scale == 120, "a scale is adopted when none is set")
Check(Kit.AdoptScale(80) == false and TiboKitDB.scale == 120, "not over a set one")
Kit.SetWindowScale(100)

-- The side panel stays on the screen --------------------------------------------

-- Whether `frame` is all on the screen; and its edges, in the screen's units.
local function Inside(frame)
    local left, bottom, right, top = Rect(frame)
    return left ~= nil and left > -1e-6 and bottom > -1e-6 and right < UIParent._w + 1e-6
        and top < UIParent._h + 1e-6
end
local function Left(frame) return (Rect(frame)) end
local function Right(frame) return (select(3, Rect(frame))) end
local function Top(frame) return (select(4, Rect(frame))) end

-- A narrow screen with the window in its middle: no room on either side, so
-- the window moves over, its top kept, and nothing is saved.
UIParent._w, UIParent._h = 1366, 768
local wide = Shell("TiboKitTestWide", 900, 600)
local widePanel = Kit.SidePanel(wide, 360, "Settings", ICON, Kit.HEADER)
wide:Show()
local wideTop = Top(wide)
widePanel:Dock()
widePanel:Show()
Check(Near(wide:GetScale(), 1) and Inside(wide) and Inside(widePanel),
    "the window in the middle of a narrow screen: the window and its panel on the screen")
Check(Left(widePanel) > Right(wide) and Near(Right(widePanel), 1366) and Near(Top(wide), wideTop),
    "it moved left just enough for the panel on its right, its top kept")
Check(TiboKitDB.windows.TiboKitTestWide == nil, "the window moved for its panel: no place saved")
widePanel:Hide()
wide:Hide()

-- Too wide for both even at the smallest scale: the window goes to the edge
-- and no further, the panel sticking out.
local huge = Shell("TiboKitTestHuge", 2400, 300)
local hugePanel = Kit.SidePanel(huge, 500, "Settings", ICON, Kit.HEADER)
huge:Show()
hugePanel:Dock()
hugePanel:Show()
Check(Near(huge:GetScale(), 0.5) and Inside(huge) and Near(Left(huge), 0) and Left(hugePanel) > Right(huge),
    "too wide for both at the smallest scale: the window stays on the screen")
hugePanel:Hide()
huge:Hide()

-- The scale raised while the panel shows, then a narrower screen.
local grow = Shell("TiboKitTestGrow", 600, 400)
local growPanel = Kit.SidePanel(grow, 300, "Settings", ICON, Kit.HEADER)
grow:Show()
growPanel:Dock()
growPanel:Show()
Check(Left(growPanel) > Right(grow) and Near(Left(grow), 383) and Inside(growPanel),
    "room on the right: the panel there, the window where it was")
Kit.SetWindowScale(130)
Check(Near(grow:GetScale(), 1.3) and Inside(grow) and Inside(growPanel) and Left(growPanel) > Right(grow),
    "the scale raised while the panel shows: both still on the screen")
UIParent._w = 1100
Fire("DISPLAY_SIZE_CHANGED")
Check(Near(grow:GetScale(), (1100 - 40) / 904) and Inside(grow) and Inside(growPanel),
    "a narrower screen while the panel shows: both still on the screen")
UIParent._w = 1366
Fire("DISPLAY_SIZE_CHANGED")

-- A drag with the panel open, at 130%, with an OnDragStop hook that holds the
-- window by its top left corner and saves that, as TiboCraftProfit's does.
grow:HookScript("OnDragStop", function()
    local left, top = grow:GetLeft(), grow:GetTop()
    grow:ClearAllPoints()
    grow:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    grow:SavePlace()
end)
local function Drag(x, y) -- the window's top left corner dropped at x, y, in its own scale
    grow._scripts.OnDragStart(grow)
    grow:ClearAllPoints()
    grow:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
    grow._scripts.OnDragStop(grow)
end
local function SavedWhereItIs()
    local place = TiboKitDB.windows.TiboKitTestGrow
    return place and place[1] == "TOPLEFT" and place[2] == "BOTTOMLEFT" and Near(place[3], Left(grow))
        and Near(place[4], Top(grow))
end
Drag(440, 500) -- against the right edge, with room on its left
Check(Right(growPanel) < Left(grow) and Inside(grow) and Inside(growPanel) and Near(Left(grow), 440 * 1.3),
    "dragged to the right edge: the panel moves to the left, the window stays where it was dropped")
Check(SavedWhereItIs(), "and the place saved is where it was dropped")
Drag(225, 500) -- the middle, a little more room on the right: no room on either side
Check(Left(growPanel) > Right(grow) and Inside(grow) and Inside(growPanel) and Near(Right(growPanel), 1366)
    and Near(Top(grow), 500 * 1.3), "dragged to the middle: the window moves left for the panel on its right, "
    .. "its top where it was dropped")
Check(SavedWhereItIs(), "and the place saved is where the window ends up")
Drag(235, 500) -- the middle, a little more room on the left
Check(Right(growPanel) < Left(grow) and Inside(grow) and Inside(growPanel) and Near(Left(growPanel), 0)
    and Near(Top(grow), 500 * 1.3), "dragged a little right of the middle: the window moves right for the panel "
    .. "on its left")
Check(SavedWhereItIs(), "and the place saved is where the window ends up, again")
growPanel:Hide()
grow:Hide()
Kit.SetWindowScale(100)

-- A typed value: only Enter and a click elsewhere take it ----------------------

local settings = Shell("TiboKitTestSettings", 400, 300)
local commits, redraws = 0, {}
Kit.SettingsCard(settings, 0, 0, 360, "General", {
    { "Window size, %", "How big every Tibo window is drawn.", boxes = { {
        function() return tostring(math.floor(Kit.WindowScale() * 100 + 0.5)) end,
        function(text)
            commits = commits + 1
            local value = tonumber(text)
            if value then
                Kit.SetWindowScale(value)
            end
        end } } },
}, { redraws = redraws, onChanged = function() for _, redraw in ipairs(redraws) do redraw() end end })
local box
for _, frame in ipairs(made) do
    if frame._kind == "EditBox" then
        box = frame
    end
end
settings:Show()
-- What the box shows and how many commits there were before `text` is typed.
local function Type(text)
    local shown, count = box:GetText(), commits
    box:SetFocus()
    box:SetText(text)
    return shown, count
end
-- Nothing taken since: the value and the box as they were, no focus.
local function Unchanged(shown, count)
    return commits == count and box:GetText() == shown and Near(Kit.WindowScale(), tonumber(shown) / 100)
        and not box:HasFocus()
end
Check(box:GetText() == "100", "the box shows the value")
local shown, count = Type("1")
box._scripts.OnEscapePressed(box)
Check(Unchanged(shown, count), "Escape puts the value back and takes nothing")
shown, count = Type("1")
box._scripts.OnEvent(box, "PLAYER_REGEN_DISABLED")
Check(Unchanged(shown, count), "a fight starting puts it back and takes nothing")
box._scripts.OnEvent(box, "PLAYER_REGEN_DISABLED") -- (the box without the focus)
shown, count = Type("120")
box._scripts.OnEnterPressed(box)
Check(commits == count + 1 and Near(Kit.WindowScale(), 1.2) and box:GetText() == "120" and not box:HasFocus(),
    "Enter takes it, a fight started on the box without the focus notwithstanding")
shown, count = Type("90")
box:ClearFocus()
Check(commits == count + 1 and Near(Kit.WindowScale(), 0.9) and box:GetText() == "90", "a click elsewhere takes it")
shown, count = box:GetText(), commits
InCombatLockdown = function() return true end
box:SetFocus()
InCombatLockdown = function() return false end
Check(Unchanged(shown, count), "the focus taken in a fight: let go, nothing taken")
local plainBox = Kit.EditBox(settings, 120, 24)
plainBox:SetFocus()
plainBox:SetText("half typed")
plainBox._scripts.OnEscapePressed(plainBox)
Check(not plainBox:HasFocus() and plainBox:GetText() == "half typed", "Escape in a plain edit box keeps its text")
settings:Hide()
Kit.SetWindowScale(100)

-- The header's title stops before the header's controls ------------------------

-- A 400 wide window in the middle of the screen: its close button's left
-- edge 40 in from its right, the title from 56 in, so 296 of room.
local LONG = "A title far too long for the header of a window four hundred pixels wide"
local fits = Shell("TiboKitTestTitleFits", 400, 300)
Check((fits.title._w or 0) == 0, "a title that fits keeps its own width")
local cut = Shell("TiboKitTestTitleCut", 400, 300, { title = LONG })
Check(cut.title._w == 296 and cut.title._nowrap == true and cut.title._text == LONG,
    "a long title is cut 8 before the close button")
cut.title:SetText("Short")
Check((cut.title._w or 0) == 0, "a shorter title set later takes its own width again")
cut.title:SetText(LONG)
Check(cut.title._w == 296, "a long title set later is cut")
local search = Kit.FlatButton(cut, 80, "Settings")
search:SetPoint("RIGHT", cut.close, "LEFT", -6, 0)
local built = pcall(Kit.TitleBefore, cut.title, search)
Check(built and cut.title._w == 296 - 86, "an addon's own header control: the title is cut 8 before it")
local side = Kit.SidePanel(cut, 300, LONG, ICON, Kit.HEADER)
side:Dock()
side:Show()
Check(side.title._w == 300 - 40 - 8 - 56, "a side panel's title is cut before its close button, once it is placed")
side:Hide()
cut:SetWidth(500)
cut._scripts.OnSizeChanged(cut, 500, 300)
Check(cut.title._w == 396 - 86, "a window made wider: its title is cut again, to the new room")

-- A window of text to copy -----------------------------------------------------

built = pcall(function()
    local copy = Kit.TextWindow("TiboKitTestText", { title = "Text", icon = ICON })
    -- (the game measures the text: here 14 a line)
    function copy.measure:GetStringHeight()
        local lines = 1
        for _ in self._text:gmatch("\n") do
            lines = lines + 1
        end
        return lines * 14
    end
    local bar
    for _, frame in ipairs(made) do
        if frame._kind == "Slider" and frame._points[1] and frame._points[1].rel == copy.scroll then
            bar = frame
        end
    end
    copy:ShowText("one line", "Title", "Help")
    Check(copy:IsShown() and copy.edit._h == 14 + 8 and not bar._shown and copy.edit:HasFocus(),
        "a text that fits: no scroll bar, the text taking the focus")
    copy:ShowText(string.rep("line\n", 59) .. "line")
    local view = copy.scroll:GetHeight()
    Check(copy.edit._h == 60 * 14 + 8 and view > 0 and bar._shown and bar._high == copy.edit._h - view,
        "a text taller than the window scrolls, as far as its end")
    copy.edit._scripts.OnEvent(copy.edit, "PLAYER_REGEN_DISABLED")
    Check(not copy.edit:HasFocus(), "a fight starting takes the focus from the text")
    InCombatLockdown = function() return true end
    copy:ShowText("in a fight")
    InCombatLockdown = function() return false end
    Check(not copy.edit:HasFocus() and copy.edit:GetText() == "in a fight", "in a fight it shows without the focus")
    copy:Hide()
end)
Check(built, "Kit.TextWindow is built and shown")

-- A resizable window -----------------------------------------------------------

-- A shell with `resize` (`bounds`), its onResize calls kept: { width, height }.
local function Resizable(name, width, height, bounds, more)
    local calls = {}
    bounds.onResize = function(frame, w, h)
        calls[#calls + 1] = { w, h, frame = frame }
    end
    local options = { resize = bounds }
    for key, value in pairs(more or {}) do
        options[key] = value
    end
    return Shell(name, width, height, options), calls
end
local function Size(frame, width, height)
    return frame._w == width and frame._h == height
end
local function Told(calls, count, width, height)
    local last = calls[#calls]
    return #calls == count and (count == 0 or last[1] == width and last[2] == height)
end
local function Screen(width, height)
    UIParent._w, UIParent._h = width, height
    Fire("DISPLAY_SIZE_CHANGED")
end
local WIDE = function() return { minWidth = 500, minHeight = 300, maxWidth = 3000, maxHeight = 2000, auto = true } end

-- The automatic size (`auto`): 65% of the room, never under the base size.
Screen(1365, 768) -- (a 1920 by 1080 screen at UI scale 1)
local auto, autoCalls = Resizable("TiboKitTestAuto", 600, 400, WIDE(), { status = true })
Check(auto._resizable == true and auto.grip ~= nil and auto._bounds[1] == 500 and auto._bounds[4] == 2000,
    "a resizable window: resizable, with its bounds and a grip")
Check(Size(auto, 887, 499) and #autoCalls == 0, "sized as it is made, its addon not told while building it")
auto:Show()
Check(Size(auto, 887, 499) and Told(autoCalls, 1, 887, 499) and autoCalls[1].frame == auto and Near(auto:GetScale(), 1),
    "1365 x 768: 65% of the screen, told once as it first shows")
Check(auto.statusLine._w == 887 - 64 and auto.statusNotice._points[1].x == -28,
    "its status line as wide as it, its notice clear of the grip")
auto:Hide()
auto:Show()
Check(#autoCalls == 1, "shown again at the same size: not told again")
Screen(2838, 1200) -- (this machine's game)
Check(Size(auto, 1845, 780) and Told(autoCalls, 2, 1845, 780), "2838 x 1200: 1845 x 780, told")
Screen(1920, 1080) -- (the render tool's screen)
Check(Size(auto, 1248, 702) and Told(autoCalls, 3, 1248, 702), "1920 x 1080: 1248 x 702")
auto:Hide()
Screen(1365, 768)
local baseBig = Resizable("TiboKitTestAutoBig", 960, 680, WIDE())
baseBig:Show()
Check(Size(baseBig, 960, 680) and Near(baseBig:GetScale(), 1), "a base size over 65% of the screen stays")
baseBig:Hide()
local fixed = Resizable("TiboKitTestAutoFixed", 600, 400, { minWidth = 500, maxWidth = 3000, auto = true })
fixed:Show()
Check(Size(fixed, 887, 400) and fixed._bounds[2] == 400 and fixed._bounds[4] == 400,
    "an axis without bounds keeps its base size")
fixed:Hide()
Kit.SetWindowScale(70)
local scaled70 = Resizable("TiboKitTestAuto70", 400, 300, WIDE())
scaled70:Show()
Check(Size(scaled70, 1268, 713) and Near(scaled70:GetScale(), 0.7), "at 70%: 65% of the room at that scale")
scaled70:Hide()
Kit.SetWindowScale(150)
scaled70:Show()
Check(Size(scaled70, 592, 333) and Near(scaled70:GetScale(), 1.5), "/tibo scale 150 sizes it again")
scaled70:Hide()
Kit.SetWindowScale(100)

-- Too big for the screen: the size gives way first, down to its minimum,
-- and only then the scale.
TiboKitDB.sizes = { TiboKitTestFitting = { 1000, 700 } }
Screen(800, 600)
local fitted, fittedCalls = Resizable("TiboKitTestFitting", 600, 400, WIDE())
fitted:Show()
Check(Size(fitted, 760, 560) and Near(fitted:GetScale(), 1) and Told(fittedCalls, 1, 760, 560),
    "a saved size too big for the screen: smaller, at the player's scale")
Screen(450, 330)
Check(Size(fitted, 500, 300) and Near(fitted:GetScale(), (450 - 40) / 500) and Told(fittedCalls, 2, 500, 300),
    "at its minimum, the scale shrinks")
Check(TiboKitDB.sizes.TiboKitTestFitting[1] == 1000 and TiboKitDB.sizes.TiboKitTestFitting[2] == 700,
    "fitting the screen keeps the saved size")
Screen(1365, 768)
Check(Size(fitted, 1000, 700) and Near(fitted:GetScale(), 1), "room again: the saved size")
fitted:Hide()
Kit.SetWindowScale(70)
TiboKitDB.sizes.TiboKitTestFitting = { 1900, 1000 }
fitted:Show()
Check(Size(fitted, 1892, 1000) and Near(fitted:GetScale(), 0.7),
    "at 70%: the margin is the screen's, so a size that fits keeps the player's scale")
fitted:Hide()
Kit.SetWindowScale(100)

-- The side panel's width is taken off the room while it shows.
local docked, dockedCalls = Resizable("TiboKitTestDocked", 600, 400, WIDE())
local dockedPanel = Kit.SidePanel(docked, 300, "Settings", ICON, Kit.HEADER)
docked:Show()
Check(Size(docked, 887, 499), "the panel hidden: the whole room")
dockedPanel:Dock()
dockedPanel:Show()
Check(Size(docked, 690, 499) and Told(dockedCalls, 2, 690, 499) and Inside(docked) and Inside(dockedPanel),
    "the panel shown: its width and gap taken off, both on the screen")
dockedPanel:Hide()
Check(Size(docked, 887, 499) and Told(dockedCalls, 3, 887, 499), "the panel hidden again: the whole room")
docked:Hide()

-- A saved size: restored as it first shows, kept within the bounds.
TiboKitDB.sizes.TiboKitTestSaved = { 700, 450 }
TiboKitDB.sizes.TiboKitTestClamped = { 5000, 100 }
local saved, savedCalls = Resizable("TiboKitTestSaved", 600, 400, WIDE())
saved:Show()
Check(Size(saved, 700, 450) and Told(savedCalls, 1, 700, 450), "a saved size is restored and laid out")
saved:Hide()
local clamped = Resizable("TiboKitTestClamped", 600, 400, WIDE())
clamped:Show()
Check(Size(clamped, 1325, 300) and TiboKitDB.sizes.TiboKitTestClamped[1] == 5000,
    "a saved size out of the bounds and the screen: kept within, not overwritten")
clamped:Hide()
TiboKitDB.sizes.TiboKitTestBadSize = { "wide", 400 }
local badSize = Resizable("TiboKitTestBadSize", 600, 400, WIDE())
badSize:Show()
Check(Size(badSize, 887, 499), "a malformed saved size is ignored")
badSize:Hide()

-- The grip: a click that changes nothing saves nothing.
local grip, gripCalls = Resizable("TiboKitTestGrip", 600, 400, WIDE())
grip:Show()
local handle = grip.grip
handle._scripts.OnMouseDown(handle, "LeftButton")
Check(grip._sizingFrom == "BOTTOMRIGHT" and grip._points[1].point == "TOPLEFT" and grip._points[1].rel == UIParent
    and grip._bounds[3] == 1325 and grip._bounds[4] == 728, "pressed: held by its top left, sized within the room")
handle._scripts.OnMouseUp(handle, "LeftButton")
Check(grip._sizingFrom == nil and TiboKitDB.sizes.TiboKitTestGrip == nil and TiboKitDB.windows.TiboKitTestGrip == nil
    and grip._points[1].point == "CENTER" and Size(grip, 887, 499) and #gripCalls == 1,
    "a click without a change: nothing saved, the anchor put back, its addon not told")
handle._scripts.OnMouseDown(handle, "RightButton")
Check(grip._sizingFrom == nil, "the right button resizes nothing")

-- A drag: laid out once a frame, the scale held, the size and place saved.
local left, top = Left(grip), Top(grip)
local scale = grip:GetScale()
handle._scripts.OnMouseDown(handle, "LeftButton")
grip:SetSize(900, 520) -- (the game resizing it, a frame at a time)
grip:SetSize(920, 530)
Check(#gripCalls == 1, "sizing: not laid out at each change")
handle._scripts.OnUpdate(handle, 0.016)
Check(Told(gripCalls, 2, 920, 530), "laid out once, on the next frame")
handle._scripts.OnUpdate(handle, 0.016)
Check(#gripCalls == 2, "not again without a change")
UIParent._w, UIParent._h = 800, 600
Fire("DISPLAY_SIZE_CHANGED")
Kit.SetWindowScale(120)
Check(Near(grip:GetScale(), scale) and Size(grip, 920, 530), "while sizing, neither the screen nor the scale refits it")
Kit.SetWindowScale(100)
UIParent._w, UIParent._h = 1365, 768
grip:SetSize(940.4, 540.6)
handle._scripts.OnMouseUp(handle, "LeftButton")
at = TiboKitDB.sizes.TiboKitTestGrip
Check(Size(grip, 940, 541) and at and at[1] == 940 and at[2] == 541 and Told(gripCalls, 3, 940, 541),
    "let go: rounded, saved, laid out")
Check(handle._scripts.OnUpdate == nil and grip._sizingFrom == nil, "let go: no more sizing")
at = TiboKitDB.windows.TiboKitTestGrip
Check(at and at[1] == "TOPLEFT" and at[2] == "BOTTOMLEFT" and Near(at[3], left) and Near(at[4], top)
    and Near(Left(grip), left) and Near(Top(grip), top), "its top left corner stayed, and the place is saved")
Fire("DISPLAY_SIZE_CHANGED")
Check(Size(grip, 940, 541) and #gripCalls == 3, "afterwards the saved size holds")
handle._scripts.OnMouseDown(handle, "LeftButton")
grip:SetSize(960, 560)
handle._scripts.OnUpdate(handle, 0.016)
handle._scripts.OnMouseUp(handle, "LeftButton")
Check(Told(gripCalls, 5, 960, 560), "let go after the last frame's layout: told once more, at the end")

-- Kept within the bounds and the room by the kit too.
handle._scripts.OnMouseDown(handle, "LeftButton")
grip:SetSize(5000, 100)
handle._scripts.OnMouseUp(handle, "LeftButton")
at = TiboKitDB.sizes.TiboKitTestGrip
Check(Size(grip, 1325, 300) and at[1] == 1325 and at[2] == 300, "a size past the bounds is kept within them")

-- A double click forgets the size, whichever way its clicks come.
handle._scripts.OnDoubleClick(handle, "LeftButton")
Check(TiboKitDB.sizes.TiboKitTestGrip == nil and Size(grip, 887, 499) and Told(gripCalls, 7, 887, 499),
    "a double click: back to the automatic size")
handle._scripts.OnMouseDown(handle, "LeftButton")
grip:SetSize(1000, 600)
handle._scripts.OnDoubleClick(handle, "LeftButton")
handle._scripts.OnMouseUp(handle, "LeftButton")
Check(TiboKitDB.sizes.TiboKitTestGrip == nil and grip._sizingFrom == nil and Size(grip, 887, 499),
    "a double click while still held: the resizing dropped, the size forgotten")

-- Hidden while it is being resized: done as it shows again.
handle._scripts.OnMouseDown(handle, "LeftButton")
grip:SetSize(1000, 600)
grip:Hide()
grip:Show()
Check(grip._sizingFrom == nil and handle._scripts.OnUpdate == nil and TiboKitDB.sizes.TiboKitTestGrip[1] == 1000,
    "hidden while resized: the resizing ends as it shows again")
grip:Hide()

-- A double click with nothing saved writes nothing.
local sizesBefore = TiboKitDB.sizes
TiboKitDB.sizes = nil
grip.grip._scripts.OnDoubleClick(grip.grip, "LeftButton")
Check(TiboKitDB.sizes == nil, "a double click with no size saved: no sizes made")
TiboKitDB.sizes = sizesBefore

-- A window without `resize` is as it was.
local still = Shell("TiboKitTestStill", 600, 400)
still:Show()
Check(Size(still, 600, 400) and still.grip == nil and still._resizable == nil and still._bounds == nil,
    "without resize: its own size, no grip, not resizable")
still._scripts.OnDragStart(still)
still._scripts.OnDragStop(still)
Check(TiboKitDB.sizes.TiboKitTestStill == nil and TiboKitDB.windows.TiboKitTestStill ~= nil,
    "without resize: a drag saves its place, no size")
still:Hide()

-- At its base size (no `auto`): the size it is given until the player
-- resizes it, on both axes, kept and reopened at.
Screen(1365, 768)
local BOTH = function() return { minWidth = 400, minHeight = 250, maxWidth = 4000, maxHeight = 4000 } end
local base, baseCalls = Resizable("TiboKitTestBase", 600, 400, BOTH(), { status = true, title = LONG })
Check(Size(base, 600, 400) and base._bounds[1] == 400 and base._bounds[2] == 250,
    "without auto: its base size as it is made, with its bounds")
base:Show()
Check(Size(base, 600, 400) and Told(baseCalls, 1, 600, 400) and Near(base:GetScale(), 1),
    "without auto: shown at its base size, told once")
Screen(2838, 1200)
Check(Size(base, 600, 400) and #baseCalls == 1, "without auto: another screen keeps its base size")
Screen(1365, 768)
local baseGrip = base.grip
baseGrip._scripts.OnMouseDown(baseGrip, "LeftButton")
Check(base._bounds[3] == 1325 and base._bounds[4] == 728, "pressed: both axes free up to the room on the screen")
base:SetSize(820, 560)
baseGrip._scripts.OnUpdate(baseGrip, 0.016)
Check(Told(baseCalls, 2, 820, 560) and base.statusLine._w == 820 - 64 and base.title._w == 820 - 40 - 8 - 56,
    "dragged wider and taller: laid out, its status line and title following")
baseGrip._scripts.OnMouseUp(baseGrip, "LeftButton")
at = TiboKitDB.sizes.TiboKitTestBase
Check(Size(base, 820, 560) and at and at[1] == 820 and at[2] == 560 and Told(baseCalls, 3, 820, 560),
    "let go: both axes saved")
base:Hide()
Screen(1920, 1080)
base:Show()
Check(Size(base, 820, 560), "reopened, on another screen: the saved size")
base:Hide()
Screen(1365, 768)
local again = Resizable("TiboKitTestBase", 600, 400, BOTH())
Check(Size(again, 820, 560), "made again, as after a reload: the saved size as it is made")
base:Show()
baseGrip._scripts.OnMouseDown(baseGrip, "LeftButton")
base:SetSize(450, 300)
baseGrip._scripts.OnUpdate(baseGrip, 0.016)
Check(base.title._w == 450 - 40 - 8 - 56 and base.statusLine._w == 450 - 64,
    "dragged narrower: the title cut again before the close button")
base:SetSize(100, 100)
baseGrip._scripts.OnMouseUp(baseGrip, "LeftButton")
at = TiboKitDB.sizes.TiboKitTestBase
Check(Size(base, 400, 250) and at[1] == 400 and at[2] == 250, "smaller than its minimum: kept at it, on both axes")
baseGrip._scripts.OnDoubleClick(baseGrip, "LeftButton")
Check(TiboKitDB.sizes.TiboKitTestBase == nil and Size(base, 600, 400), "a double click: back to its base size")
-- A status line its addon narrowed stands while the width does not change.
base.statusLine:SetWidth(600 - 64 - 340)
base:Hide()
base:Show()
baseGrip._scripts.OnMouseDown(baseGrip, "LeftButton")
baseGrip._scripts.OnMouseUp(baseGrip, "LeftButton")
Check(base.statusLine._w == 600 - 64 - 340, "a status line its addon narrowed: kept on show and a click on the grip")
baseGrip._scripts.OnMouseDown(baseGrip, "LeftButton")
base:SetSize(700, 400)
baseGrip._scripts.OnMouseUp(baseGrip, "LeftButton")
Check(base.statusLine._w == 700 - 64, "the width changed: the status line as wide as the window again")
baseGrip._scripts.OnDoubleClick(baseGrip, "LeftButton")
base:Hide()

-- `auto` on one axis: that one from the screen, the other its base.
local autoHeight = Resizable("TiboKitTestAutoHeight", 600, 400, { minHeight = 300, maxHeight = 2000,
    minWidth = 400, maxWidth = 4000, auto = "height" })
local autoWidth = Resizable("TiboKitTestAutoWidth", 600, 400, { minHeight = 300, maxHeight = 2000,
    minWidth = 400, maxWidth = 4000, auto = "width" })
Check(Size(autoHeight, 600, 499) and Size(autoWidth, 887, 400), "auto on one axis: 65% of the screen on it only")

-- A window sized to its content (SetBaseSize): until the player resizes it.
local content, contentCalls = Resizable("TiboKitTestContent", 600, 200, BOTH())
content:Show()
content:SetBaseSize(600, 330)
Check(Size(content, 600, 330) and Told(contentCalls, 2, 600, 330), "SetBaseSize: sized again, and told")
local contentGrip = content.grip
contentGrip._scripts.OnMouseDown(contentGrip, "LeftButton")
content:SetSize(700, 260)
contentGrip._scripts.OnMouseUp(contentGrip, "LeftButton")
content:SetBaseSize(600, 380)
Check(Size(content, 700, 260), "SetBaseSize after a drag: the saved size holds")
contentGrip._scripts.OnDoubleClick(contentGrip, "LeftButton")
Check(Size(content, 600, 380), "a double click: back to the base it was given last")
content:Hide()

-- A drag with the side panel shown: docked to it all along, as tall, and
-- docked again where it fits as the grip is let go.
local paneled = Resizable("TiboKitTestPaneled", 600, 400, BOTH())
local paneledSide = Kit.SidePanel(paneled, 300, "Settings", ICON, Kit.HEADER)
paneled:Show()
paneledSide:Dock()
paneledSide:Show()
local paneledGrip = paneled.grip
paneledGrip._scripts.OnMouseDown(paneledGrip, "LeftButton")
Check(paneled._bounds[3] == 1325 - 304, "with its panel shown: the room less the panel")
paneled:SetSize(900, 500)
paneledGrip._scripts.OnUpdate(paneledGrip, 0.016)
Check(paneledSide._points[1].rel == paneled and Near(paneledSide:GetHeight(), 500),
    "while dragged: the panel docked to the window, as tall")
paneledGrip._scripts.OnMouseUp(paneledGrip, "LeftButton")
Check(Size(paneled, 900, 500) and Inside(paneled) and Inside(paneledSide) and Near(paneledSide:GetHeight(), 500)
    and Near(Right(paneledSide) + 4, Left(paneled)), "let go: docked again on the side with room, both on the screen")
paneledSide:Hide()
paneled:Hide()

-- A window of text follows its size: the text wraps to the width, scrolls
-- in the height, its scroll bar above the grip's corner.
built = pcall(function()
    local copy = Kit.TextWindow("TiboKitTestTextSized", { title = "Text", icon = ICON })
    function copy.measure:GetStringHeight()
        local lines = 1
        for _ in self._text:gmatch("\n") do
            lines = lines + 1
        end
        return lines * 14
    end
    local bar
    for _, frame in ipairs(made) do
        if frame._kind == "Slider" and frame._points[1] and frame._points[1].rel == copy.scroll then
            bar = frame
        end
    end
    copy:ShowText(string.rep("line\n", 59) .. "line")
    local corner = copy.scroll._points[2]
    Check(Size(copy, 520, 346) and copy.grip ~= nil and copy.measure._w == 460 and copy.edit._w == 460
        and copy.scroll.content._w == 460 and corner.point == "BOTTOMRIGHT" and corner.y >= 22,
        "a text window: resizable at its base size, the text 60 narrower, the scroll above the grip")
    local textGrip = copy.grip
    textGrip._scripts.OnMouseDown(textGrip, "LeftButton")
    copy:SetSize(800, 600)
    textGrip._scripts.OnUpdate(textGrip, 0.016)
    local view = copy.scroll:GetHeight()
    Check(copy.measure._w == 740 and copy.edit._w == 740 and copy.scroll.content._w == 740
        and Near(view, 600 - (Kit.HEADER + 52) - 22) and bar._high == copy.edit._h - view,
        "a text window dragged: the text follows the width, the scroll the height")
    copy:SetSize(100, 100)
    textGrip._scripts.OnMouseUp(textGrip, "LeftButton")
    Check(Size(copy, 520, 220) and TiboKitDB.sizes.TiboKitTestTextSized[1] == 520 and copy.edit._w == 460,
        "a text window: no smaller than its minimum, saved")
    copy:Hide()
end)
Check(built, "a text window is resized")

-- A tour -----------------------------------------------------------------------

do
    TiboKitDB.tours = nil
    local function Combat(on)
        InCombatLockdown = function() return on end
        Fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
    end
    local function Kept() return (TiboKitDB.tours or {}).TiboKitTestTour end
    local function Click(button) button._scripts.OnClick(button, "LeftButton") end
    local picked, opened, there = 1, 0, false
    -- A window with a tour; Window() again, as after a reload, makes another of the same name.
    local toured, part, low, gone, card, outline
    local function Window()
        toured = Shell("TiboKitTestTour", 700, 500, { resize = { maxWidth = 900 } })
        toured:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        part, low, gone = CreateFrame("Frame", nil, toured), CreateFrame("Frame", nil, toured), CreateFrame("Frame", nil, toured)
        part:SetSize(200, 30)
        part:SetPoint("TOPLEFT", toured, "TOPLEFT", 20, -80)
        low:SetSize(200, 30)
        low:SetPoint("BOTTOMRIGHT", toured, "BOTTOMRIGHT", -20, 20)
        gone:Hide()
        card, outline = nil, nil
        Kit.Tour(toured, function()
            return { { title = "One", text = "First" },
                { title = "Two", text = "Second", target = function() return part end, task = "pick one.",
                    state = function() return picked end },
                { title = "Gone", text = "Never", target = function() return gone end },
                { title = "Three", text = "Third", target = function() return low end,
                    show = function() opened = opened + 1 end },
                { title = "Maybe", text = "Fourth", target = function() return there and part or gone end } }
        end)
    end
    -- (the outline is made just before the card)
    local function Find()
        for index, frame in ipairs(made) do
            if frame._parent == toured and frame.skip and frame.count then
                card, outline = frame, made[index - 1]
            end
        end
    end
    local function Wait(seconds) card._scripts.OnUpdate(card, seconds) end
    Window()
    Combat(true)
    toured:Show()
    Find()
    Check(card == nil and Kept() == nil, "a tour does not start in combat")
    Combat(false)
    Find()
    Check(card and card:IsShown() and card.title._text == "One" and Kept() == 1,
        "it starts after the fight, the window still open; its card is kept")
    Check(card._points[1].point == "CENTER" and not outline:IsShown() and card.back.state == "disabled"
        and card.count._text == kitNs.L["%d of %d"]:format(1, 3) and card.task._text == "",
        "a card about no part: in the middle, no outline, nothing to go back to; cards with nothing to show not counted")
    Click(card.next)
    Check(card.title._text == "Two" and outline:IsShown() and outline._points[1].rel == part
        and card._points[1].point == "TOPLEFT" and card._points[1].x == 20 and card._points[1].y == -(80 + 30 + 8)
        and card.task._text == kitNs.L["Try it: %s"]:format("pick one."),
        "the next card: under its part, which is outlined, saying what to try")
    Wait(5)
    Check(card.title._text == "Two", "it waits for the player")
    picked = 2
    Wait(0.1)
    Check(card.title._text == "Two" and card.task._text == kitNs.L["Well done!"], "tried: it says so")
    Wait(1.3)
    local at = card._points[1]
    Check(card.title._text == "Three" and opened == 1 and at.y == -(500 - 20 - 30 - 8 - card._h)
        and at.x == 700 - card._w - 8 and card.next.text._text == kitNs.L["Done"],
        "then the next one that has its part: show() ran, the card over it, inside the window, the last")
    toured.grip._scripts.OnMouseDown(toured.grip, "LeftButton")
    toured:SetSize(900, 500)
    toured.grip._scripts.OnMouseUp(toured.grip, "LeftButton")
    Check(card._points[1].x == 900 - card._w - 8, "the window resized: the card follows its part")
    Click(card.back)
    Check(card.title._text == "Two", "Back goes back, over the card left out")
    Combat(true)
    Check(not card:IsShown() and not outline:IsShown(), "a fight hides it")
    Combat(false)
    Check(card:IsShown() and card.title._text == "Two", "and it comes back after, on the same card")
    toured:Hide()
    Window()
    toured:Show()
    Find()
    Check(card and card.title._text == "Two", "not finished: after a reload it goes on from the same card")
    there = true
    Click(card.next)
    Check(card.count._text == kitNs.L["%d of %d"]:format(3, 4) and card.next.text._text == kitNs.L["Next"],
        "a card whose part shows by now is counted")
    Click(card.next)
    Click(card.next)
    Check(not card:IsShown() and not outline:IsShown() and Kept() == true, "Done ends it")
    toured:Hide()
    toured:Show()
    Check(not card:IsShown(), "finished, it does not start by itself again")
    Kit.StartTour(toured)
    Check(card:IsShown() and card.title._text == "One", "Kit.StartTour shows it again from the start")
    Click(card.skip)
    Check(not card:IsShown() and Kept() == true, "Skip ends it too")
    Check(Kit.TourOf(toured) == toured and Kit.TourOf(nil) == nil, "Kit.TourOf: the window with a tour, or nil")
end

if failures > 0 then
    io.write(failures, " of ", checks, " shell checks failed\n")
    os.exit(1)
end
io.write("all ", checks, " shell checks passed\n")
