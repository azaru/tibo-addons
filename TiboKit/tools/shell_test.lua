-- Offline test of TiboKit's window shell (Window.lua), not part of the addon:
-- how a window fits the screen (Kit.FitScale, frame:Fit(), the docked side
-- panel), the player's scale (Kit.SetWindowScale, /tibo scale), the saved
-- place of a window, adopting an addon's old place and scale, and all of it
-- before TiboKitDB exists. Loads the kit against TiboRoleBind's game mock (the
-- top of TiboRoleBind/tools/preview.lua, up to where it loads the addons).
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
-- and hide, OnSizeChanged as their size changes. GetPoint answers the first
-- point set; SetClampedToScreen is kept. A slider gets GetValue, which
-- Kit.Scroll reads.
local made = {}
local MockCreateFrame = CreateFrame
local function Script(frame, name, ...)
    local run = frame._scripts[name]
    if run then
        run(frame, ...)
    end
end
function CreateFrame(kind, name, parent, template)
    local frame = MockCreateFrame(kind, name, parent, template)
    made[#made + 1] = frame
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
    if kind == "Slider" then
        local SetValue = frame.SetValue
        function frame:SetValue(value)
            self._value = value
            SetValue(self, value)
        end
        function frame:GetValue() return self._value or 0 end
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
for line in io.lines("TiboKit.toc") do
    if line:match("%.lua$") then
        assert(loadfile(line))("TiboKit", {})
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

-- The kit's own window ---------------------------------------------------------

SlashCmdList.TIBO("rested")
local rested = TiboKitRestedFrame
Check(rested and rested:IsShown() and rested.title._text == "Rested XP" and rested.close ~= nil,
    "the rested XP window is a shell")
Check(rested.statusLine == nil and Near(rested:GetScale(), 1), "no status bar, drawn at 1")

if failures > 0 then
    io.write(failures, " of ", checks, " shell checks failed\n")
    os.exit(1)
end
io.write("all ", checks, " shell checks passed\n")
