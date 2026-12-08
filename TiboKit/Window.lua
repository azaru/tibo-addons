-- TiboKit window parts: the window frame, which fits the screen and opens
-- where the player left it; the whole shell of a Tibo window (Kit.Shell);
-- its header, its title kept clear of the header's controls
-- (Kit.TitleBefore), close button, header tabs and their places
-- (Kit.PlaceTabs), the panel docked beside it and the status bar along its
-- bottom; a window of text to copy (Kit.TextWindow); /tibo scale, how big
-- every window is, and /tibo theme, how every window is drawn (Theme.lua),
-- which the player sets through Kit.ChooseTheme, with the game's dialog
-- offering to reload the interface.
--
-- Account-wide, in TiboKitDB (the kit's SavedVariables; its other keys are
-- Theme.lua's, Rested.lua's and Check.lua's):
--   scale = how big every Tibo window is drawn, in percent, 70 to 150
--     (nil: 100)
--   windows[name] = { point, relativePoint, x, y }: where the player left
--     the window of global name `name`, anchored to UIParent; x and y are in
--     the screen's units (UIParent's), GetPoint()'s offsets times the
--     window's scale, so the place holds whatever the scale is
-- License: GPL-3.0-or-later.
local Kit = TiboKit
local L = select(2, ...).L
local Color, Text, Skin, Shadow, Fade = Kit.Color, Kit.Text, Kit.Skin, Kit.Shadow, Kit.Fade
local Art, Glow, Framed, Divider, Slice = Kit.Art, Kit.Glow, Kit.Framed, Kit.Divider, Kit.Slice
local C_WINDOW, C_HEADER, C_EDGE, C_EDGE_STRONG = Kit.C_WINDOW, Kit.C_HEADER, Kit.C_EDGE, Kit.C_EDGE_STRONG
local C_GOLD, C_EMPTY, C_TEXT, C_MUTED, C_WHITE = Kit.C_GOLD, Kit.C_EMPTY, Kit.C_TEXT, Kit.C_MUTED, Kit.C_WHITE

-- The measures every Tibo window shares: the room left free on each side of
-- the screen, the header's height, and the status bar's with one line of
-- text and with two.
local MARGIN, HEADER, FOOTER, FOOTER_TALL = 20, 52, 28, 40
Kit.MARGIN, Kit.HEADER, Kit.FOOTER, Kit.FOOTER_TALL = MARGIN, HEADER, FOOTER, FOOTER_TALL
local MIN_SCALE, MAX_SCALE = 70, 150 -- the scale a player may want, in percent
local MIN_FIT = 0.5 -- smaller is unreadable: the window sticks out instead
local PANEL_GAP = 4 -- between a window and its side panel
local ROUNDING = 0.5 -- of the screen's units, short of room: no reason to move a panel

-- Every kit window, its docked side panel, and the ones being fitted.
local windows = setmetatable({}, { __mode = "k" })
local panels = setmetatable({}, { __mode = "k" })
local fitting = setmetatable({}, { __mode = "k" })
local unplaced = setmetatable({}, { __mode = "k" }) -- made before TiboKitDB
local loaded = false -- the game has read TiboKitDB (ADDON_LOADED or PLAYER_LOGIN came)

local function SetShown(region, shown)
    if shown then
        region:Show()
    else
        region:Hide()
    end
end

-- The window fades in when it opens.
local function FadeIn(self, delta)
    local alpha = math.min(1, (self.fade or 0) + delta / 0.12)
    self.fade = alpha
    self:SetAlpha(alpha)
    if alpha >= 1 then
        self:SetScript("OnUpdate", nil)
    end
end

-- Saved data -----------------------------------------------------------------

-- TiboKitDB, or nil before the game has read it.
local function Saved()
    return type(TiboKitDB) == "table" and TiboKitDB or nil
end

-- TiboKitDB to write to, made when the player has none yet. Nil while the
-- kit's own files load: the game reads TiboKitDB after them, over anything
-- made before.
local function Store()
    if loaded and type(TiboKitDB) ~= "table" then
        TiboKitDB = {}
    end
    return Saved()
end

-- A window's place as saved: { point, relativePoint, x, y }.
local function ValidPlace(at)
    return type(at) == "table" and type(at[1]) == "string" and type(at[2]) == "string"
        and type(at[3]) == "number" and type(at[4]) == "number"
end

-- Anchors `frame` to UIParent at `at`, a place as saved. (A frame's
-- offsets are in its own scale; a place's are the screen's.)
local function Anchor(frame, at)
    local scale = frame:GetScale() or 1
    frame:ClearAllPoints()
    frame:SetPoint(at[1], UIParent, at[2], at[3] / scale, at[4] / scale)
end

-- Puts `frame` where the player left it, when that was saved.
local function Place(frame)
    local saved = Saved()
    local at = saved and type(saved.windows) == "table" and saved.windows[frame:GetName()]
    if ValidPlace(at) then
        Anchor(frame, at)
    end
end

-- Keeps where `frame`, a kit window, is now, to open there next time.
local function SavePlace(frame)
    local point, _, relative, x, y = frame:GetPoint()
    local scale = frame:GetScale() or 1
    local at, name, saved = { point, relative, x and x * scale, y and y * scale }, frame:GetName(), Store()
    if saved and name and ValidPlace(at) then
        if type(saved.windows) ~= "table" then
            saved.windows = {}
        end
        saved.windows[name] = at
    end
end

-- Fitting the screen -------------------------------------------------------

-- How big the player wants every Tibo window drawn (/tibo scale), as a
-- factor: 1 is 100%.
function Kit.WindowScale()
    local saved = Saved()
    local percent = saved and tonumber(saved.scale) or 100
    return math.max(MIN_SCALE, math.min(MAX_SCALE, percent)) / 100
end

-- The scale to draw a `width` by `height` frame at (in UIParent's units) so
-- it fits a `screenWidth` by `screenHeight` screen with Kit.MARGIN free on
-- every side: `wanted` at most, and never under 0.5, where it would be
-- unreadable (it sticks out then; being clamped keeps it in reach).
function Kit.FitScale(width, height, screenWidth, screenHeight, wanted)
    local room = math.min((screenWidth - 2 * MARGIN) / width, (screenHeight - 2 * MARGIN) / height)
    return math.max(MIN_FIT, math.min(wanted, room))
end

-- Moves `frame` held by one point to UIParent (or the screen), as the kit
-- or a drag leaves it: its offsets times `ratio`, which keeps it where it is
-- on the screen as its scale changes by `ratio` (the old scale over the
-- new), then `dx` to the right, in its own scale. Any other anchoring is
-- left alone. GetNumPoints and GetPoint's relativeTo after a drag: not
-- tested in game.
local function MovePoint(frame, ratio, dx)
    if frame:GetNumPoints() ~= 1 then
        return
    end
    local point, relativeTo, relative, x, y = frame:GetPoint()
    if (relativeTo == nil or relativeTo == UIParent) and point and relative and x and y then
        frame:ClearAllPoints()
        frame:SetPoint(point, UIParent, relative, x * ratio + dx, y * ratio)
    end
end

-- Docks `panel` beside `frame`, its window: on the right, or on the left
-- when the screen has no room there. With room on neither side the window
-- moves sideways just enough for both, toward the side with more room, its
-- top where it was; past the kit's smallest scale, where both cannot fit,
-- only as far as keeps the window itself on the screen. The move is not
-- saved: only a drag saves a place. Without the window's edges it docks on
-- the right. Not tested in game: GetLeft and GetRight answering the new
-- place right after a SetScale or SetPoint.
local function PlacePanel(frame, panel)
    local scale = frame:GetScale() or 1
    local left, right, screen = frame:GetLeft(), frame:GetRight(), UIParent:GetWidth()
    local onLeft = false
    if left and right and screen then
        -- (the window's edges are in its own scale, the screen's width is not)
        left, right = left * scale, right * scale
        local need = ((panel:GetWidth() or 0) + PANEL_GAP) * scale
        local roomLeft, roomRight = left, screen - right
        local fitsLeft, fitsRight = roomLeft + ROUNDING >= need, roomRight + ROUNDING >= need
        onLeft = not fitsRight and (fitsLeft or roomLeft > roomRight)
        if not (fitsLeft or fitsRight) then
            local shift = onLeft and need - roomLeft or roomRight - need
            shift = math.max(-left, math.min(screen - right, shift))
            MovePoint(frame, 1, shift / scale)
        end
    end
    panel:ClearAllPoints()
    if onLeft then
        panel:SetPoint("TOPRIGHT", frame, "TOPLEFT", -PANEL_GAP, 0)
        panel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", -PANEL_GAP, 0)
    else
        panel:SetPoint("TOPLEFT", frame, "TOPRIGHT", PANEL_GAP, 0)
        panel:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", PANEL_GAP, 0)
    end
end

-- Sets `frame`'s scale to fit the screen at the player's scale, counting
-- its docked side panel while that is shown, or with `panelShown` while it
-- is about to be, and then docks that panel again (PlacePanel). The window
-- stays where it is on the screen, unless the panel needs it to move.
local function Refit(frame, panelShown)
    local width, height = frame:GetWidth(), frame:GetHeight()
    local screenWidth, screenHeight = UIParent:GetWidth(), UIParent:GetHeight()
    if fitting[frame] or not (width and height and screenWidth and screenHeight and width > 0 and height > 0) then
        return
    end
    local panel = panels[frame]
    local docked = panel and (panelShown or panel:IsShown())
    if docked then
        width = width + (panel:GetWidth() or 0) + PANEL_GAP
    end
    local scale, old = Kit.FitScale(width, height, screenWidth, screenHeight, Kit.WindowScale()), frame:GetScale() or 1
    if math.abs(old - scale) > 0.0001 then
        -- (a window that sets its own size again as it is scaled comes back here)
        fitting[frame] = true
        frame:SetScale(scale)
        MovePoint(frame, old / scale, 0)
        fitting[frame] = nil
    end
    if docked then
        PlacePanel(frame, panel)
    end
end

-- frame:Fit(), on a kit window: fits it again.
local function Fit(frame)
    Refit(frame)
end

local function FitAll()
    for frame in pairs(windows) do
        Fit(frame)
    end
end

-- Sets how big every Tibo window is drawn, `percent` from 70 to 150 (kept
-- within, rounded), and fits every kit window again. False when `percent`
-- is not a number, or while the kit's saved data is not loaded.
function Kit.SetWindowScale(percent)
    percent = tonumber(percent)
    local saved = Store()
    if not (percent and saved) then
        return false
    end
    percent = math.floor(math.max(MIN_SCALE, math.min(MAX_SCALE, percent)) + 0.5)
    saved.scale = percent ~= 100 and percent or nil
    FitAll()
    return true
end

-- For an addon that kept its window's place or the scale itself before the
-- kit did; call it from its ADDON_LOADED or later, before making the
-- window. Kit.AdoptPlace records `at` ({ point, relativePoint, x, y }) as
-- where window `name` opens, when the kit has no place for it; `at` is
-- taken as it is, its offsets as the screen's units (which a window's own
-- are at scale 1, where an addon's old place was saved).
-- Kit.AdoptScale sets the scale to `percent` when none is stored (100 is
-- stored as none: drop the old setting after the first call). Each returns
-- whether it took it.
function Kit.AdoptPlace(name, at)
    local saved = Store()
    if not (saved and type(name) == "string" and ValidPlace(at)) then
        return false
    end
    if type(saved.windows) ~= "table" then
        saved.windows = {}
    end
    if ValidPlace(saved.windows[name]) then
        return false
    end
    saved.windows[name] = { at[1], at[2], at[3], at[4] }
    return true
end

function Kit.AdoptScale(percent)
    local saved = Store()
    if not saved or saved.scale ~= nil then
        return false
    end
    return Kit.SetWindowScale(percent)
end

Kit.AddCommand("scale", "[70-150]",
    L["how big every Tibo window is drawn, in percent; a window shrinks further when the screen has no room for it"],
    function(rest)
        if rest ~= "" and not Kit.SetWindowScale(rest) then
            print(L["TiboKit: /tibo scale <70-150> sets how big every Tibo window is drawn, in percent"])
            return
        end
        print(L["TiboKit: Tibo windows are drawn at %d%%"]:format(math.floor(Kit.WindowScale() * 100 + 0.5)))
    end)

-- The themes' names as the chat shows them, by the name typed and saved.
local THEME_NAMES = { dark = L["dark"], classic = L["classic"] }
local RELOAD_DIALOG = "TIBOKIT_THEME_RELOAD" -- (its key in StaticPopupDialogs)

-- Says the theme in chat; with `reload`, that a window opened before
-- changes after /reload.
local function SayTheme(reload)
    print(L["TiboKit: Tibo windows are drawn in the %s theme"]:format(THEME_NAMES[Kit.Theme()] or Kit.Theme())
        .. (reload and L["; a window opened before changes after /reload"] or ""))
end

-- The game's dialog offering to reload the interface: "Reload now" reloads,
-- "Later" and Esc only close it. False when it could not show, and in
-- combat, where it is not offered. As Hekili Forever's on this client
-- (Hekili/Options/Options.lua:4027-4036): shown only out of combat, and
-- ReloadUI called straight from OnAccept (a call put off with a timer is
-- blocked there); ForeverLevelingBiS/Widgets.lua:3024 finds a call from an
-- addon blocked, and runs /reload from a secure button instead. Not tested
-- in game: the dialog and its reload.
local function AskReload()
    if not (type(StaticPopupDialogs) == "table" and StaticPopup_Show and ReloadUI) then
        return false
    end
    if InCombatLockdown and InCombatLockdown() then
        return false
    end
    StaticPopupDialogs[RELOAD_DIALOG] = {
        text = L["Tibo windows show the new theme after the interface reloads."],
        button1 = L["Reload now"], button2 = L["Later"],
        OnAccept = function() ReloadUI() end,
        timeout = 0, whileDead = true, hideOnEscape = true,
        preferredIndex = 3, -- (the third popup, as Hekili's: the game's own dialogs keep the first ones untainted)
    }
    return StaticPopup_Show(RELOAD_DIALOG) ~= nil
end

-- Sets theme `name` as the player chose it (the look card, /tibo theme), as
-- Kit.SetTheme does. A window keeps the parts it was made of, so a change
-- away from the theme this session's windows are built in (Kit.BuiltTheme)
-- asks to reload the interface; without the game's dialog, or in combat,
-- the chat says it. Back to that theme, nothing is asked and the dialog goes. Returns false
-- for a name Kit.SetTheme refuses; else true, and true again when it said
-- so in chat.
function Kit.ChooseTheme(name)
    local before = Kit.Theme()
    if not Kit.SetTheme(name) then
        return false
    end
    if name == Kit.BuiltTheme() then
        if StaticPopup_Hide then
            StaticPopup_Hide(RELOAD_DIALOG)
        end
    elseif name ~= before and not AskReload() then
        SayTheme(true)
        return true, true
    end
    return true
end

Kit.AddCommand("theme", "[dark|classic]",
    L["how every Tibo window is drawn: dark, or classic as the game's own windows"],
    function(rest)
        local chosen, said = true, false
        if rest ~= "" then
            chosen, said = Kit.ChooseTheme(rest:lower())
        end
        if not chosen then
            print(L["TiboKit: /tibo theme dark or /tibo theme classic sets how every Tibo window is drawn"])
        elseif not said then
            SayTheme()
        end
    end)

-- UI_SCALE_CHANGED and DISPLAY_SIZE_CHANGED: not tested in game. Without
-- them a window still fits the screen each time it opens.
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
for _, event in ipairs({ "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
    pcall(events.RegisterEvent, events, event) -- not every client has every event
end
events:SetScript("OnEvent", function(_, event)
    if event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
        FitAll()
    elseif event == "ADDON_LOADED" or event == "PLAYER_LOGIN" then
        loaded = true -- (the first the kit sees is its own: TiboKitDB is read)
    end
end)

-- The window --------------------------------------------------------------

-- A window where the player last left it; until it is dragged, at `place`
-- ({ point, relativePoint, x, y } to UIParent, offsets in the screen's
-- units, as a saved place), or in the middle of the screen without one.
-- It is dragged with the left button and kept on the screen. Its global name
-- `name` lets Esc close it and keys its saved place. Not DIALOG: the
-- spellbook and bags must be able to sit on top, to drag spells and items
-- into it. It is drawn at the player's scale (/tibo scale), smaller when
-- the screen has no room for it: frame:Fit() runs as it is made, as it
-- shows, as its size changes and when the screen or the scale changes.
-- frame:SavePlace() keeps where it is for next time; the kit's OnDragStop
-- and frame:StopMovingOrSizing() call it, after docking a shown side panel
-- again, which may move the window. The kit sets the window's OnShow,
-- OnSizeChanged, OnDragStart and OnDragStop: add to them with HookScript,
-- and a caller's own OnDragStop calls self:StopMovingOrSizing().
function Kit.Window(name, width, height, place)
    local frame = CreateFrame("Frame", name, UIParent)
    frame:SetSize(width, height)
    if ValidPlace(place) then
        Anchor(frame, place)
    else
        frame:SetPoint("CENTER")
    end
    -- SetToplevel and SetClampedToScreen are in Blizzard's frame API
    -- documentation for 1.60.1.
    frame:SetFrameStrata("MEDIUM")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    -- A caller's own OnDragStop calls this: the place is saved all the same,
    -- where the window ends up once its panel is docked again (an OnDragStop
    -- hook reads it there). Not tested in game: shadowing the game's method
    -- on the frame, and GetPoint answering the dragged place right after it.
    local stop = frame.StopMovingOrSizing
    function frame:StopMovingOrSizing()
        stop(self)
        local panel = panels[self]
        if panel and panel:IsShown() then
            PlacePanel(self, panel)
        end
        SavePlace(self)
    end
    frame.Fit, frame.SavePlace = Fit, SavePlace
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetScript("OnShow", function(self)
        if unplaced[self] and Saved() then
            unplaced[self] = nil
            Place(self)
        end
        Fit(self)
        self.fade = 0
        self:SetAlpha(0)
        self:SetScript("OnUpdate", FadeIn)
    end)
    frame:SetScript("OnSizeChanged", Fit)
    tinsert(UISpecialFrames, name) -- Esc closes it
    if Kit.Theme() == "classic" then
        Framed(frame, "dialog", C_WINDOW)
    else
        Skin(frame, C_WINDOW, C_EDGE_STRONG)
    end
    windows[frame] = true
    if Saved() then
        Place(frame)
    else
        unplaced[frame] = true -- placed when it first shows
    end
    Fit(frame)
    return frame
end

-- Where a header's title starts, from the window's left edge: past the
-- icon's frame (18 in, 28 wide) and 10 more.
local TITLE_X = 18 + 28 + 10

-- The header of a window, `height` pixels tall: a bar a little lighter at
-- the top, a gold line on it, `icon` in a thin gold frame and a gold title,
-- one line long. On a classic window (`look`), a plain bar under the game's
-- border, ruled off with the game's divider. Returns the title.
function Kit.Header(frame, text, icon, height)
    if not frame.look then
        Shadow(frame, 6)
    end
    local header = frame:CreateTexture(nil, "BORDER")
    Color(header, C_HEADER)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(height - 1)
    if not frame.look then
        Fade(frame, "ARTWORK", 1, 24, C_WHITE, 0.05, 0, 1)
        local accent = frame:CreateTexture(nil, "OVERLAY")
        Color(accent, C_GOLD, 0.9)
        accent:SetPoint("TOPLEFT", 1, -1)
        accent:SetPoint("TOPRIGHT", -1, -1)
        accent:SetHeight(1)
    end
    local rule = frame:CreateTexture(nil, "ARTWORK")
    if frame.look then
        Divider(rule, "TOP", 1, -height)
    else
        Color(rule, C_EDGE)
        rule:SetPoint("TOPLEFT", 1, -height)
        rule:SetPoint("TOPRIGHT", -1, -height)
        rule:SetHeight(1)
    end

    local rim = frame:CreateTexture(nil, "ARTWORK")
    Color(rim, C_GOLD, 0.55)
    rim:SetSize(28, 28)
    rim:SetPoint("TOPLEFT", 18, -12)
    local image = frame:CreateTexture(nil, "OVERLAY")
    image:SetTexture(icon)
    image:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    image:SetPoint("TOPLEFT", rim, "TOPLEFT", 1, -1)
    image:SetPoint("BOTTOMRIGHT", rim, "BOTTOMRIGHT", -1, 1)

    local title = Text(frame, "GameFontNormalLarge", C_GOLD, 17)
    title:SetPoint("LEFT", rim, "RIGHT", 10, 0)
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    title:SetText(text)
    title.window = frame
    return title
end

-- Cuts header title `title` with "..." where it would come closer than 8
-- pixels to the control it stops before (title.before); a title that fits
-- keeps its own width, so what an addon anchors to its right end, or places
-- after its width, stays where it was. Left alone while the window has no
-- place yet: it is fitted again as the window shows. Not tested in game:
-- GetLeft answering before the window first shows, and SetWidth(0) giving a
-- font string its text's width again.
local function FitTitle(title)
    local left, stop = title.window:GetLeft(), title.before:GetLeft()
    if not (left and stop) then
        return
    end
    if title.cut then
        title:SetWidth(0)
        title.cut = nil
    end
    local room = stop - 8 - (left + TITLE_X)
    if (title:GetStringWidth() or 0) > room then
        title:SetWidth(math.max(1, room))
        title.cut = true
    end
end

-- Ends `title`, a header's title (Kit.Header's), 8 pixels before `control`:
-- the leftmost of the controls the header places from its right, centred
-- on the header as the close button is. Kit.Shell and Kit.SidePanel end it
-- before their close button; an addon that puts more controls there calls
-- this again with the leftmost of them. A longer title is cut with "...",
-- now and whenever it is set again (title:SetText), as the window shows or
-- changes size.
function Kit.TitleBefore(title, control)
    if not title.before then
        -- Not tested in game: a font string's own SetText shadowed on it.
        local SetText = title.SetText
        function title:SetText(text)
            SetText(self, text)
            FitTitle(self)
        end
        local function Fit() FitTitle(title) end
        title.window:HookScript("OnShow", Fit)
        title.window:HookScript("OnSizeChanged", Fit)
    end
    title.before = control
    FitTitle(title)
end

-- The close button in the top right corner of `frame`, red under the
-- mouse (the game's, lit, in the classic theme): runs `onClose`, or hides
-- `frame` without one. Returns the button.
function Kit.CloseButton(frame, onClose)
    if Kit.Theme() == "classic" then
        local close = CreateFrame("Button", nil, frame)
        close.look = "close"
        close:SetSize(26, 24)
        close:SetPoint("TOPRIGHT", -14, -14)
        local art, light = close:CreateTexture(nil, "ARTWORK"), close:CreateTexture(nil, "HIGHLIGHT")
        for _, texture in ipairs({ art, light }) do
            texture:SetSize(32, 32)
            texture:SetPoint("CENTER")
        end
        Art(art, "close")
        Art(light, "closeLight")
        Glow(light)
        -- (no pressed art with a path seen on this client: it sinks a pixel)
        close:SetScript("OnMouseDown", function() art:SetPoint("CENTER", 1, -1) end)
        close:SetScript("OnMouseUp", function() art:SetPoint("CENTER") end)
        close:SetScript("OnClick", onClose or function() frame:Hide() end)
        return close
    end
    local close = Kit.FlatButton(frame, 26, "X", onClose or function() frame:Hide() end, "danger")
    close:SetPoint("TOPRIGHT", -14, -14)
    return close
end

-- A panel docked beside `window`, `width` wide and as tall as it: the
-- window's surface, a header (`title`, `icon` and `height` as Kit.Header's;
-- `panel.title` ends before the close button, Kit.TitleBefore) and a close
-- button (`panel.close`) that runs `onClose`, or hides the panel without
-- one. It starts hidden. panel:Dock() fits the window to the
-- screen with the panel counted and puts the panel on the window's right,
-- or on its left when the screen has no room there; with room on neither
-- side the window moves sideways just enough for both, its top where it
-- was, and that place is not saved. Call it before showing the panel. While
-- the panel is shown the kit docks it again each time it fits the window
-- (the panel's OnShow and OnHide, which the kit sets: hook them, or dock
-- from your own OnShow; a new scale or screen) and when a drag of the
-- window ends.
function Kit.SidePanel(window, width, title, icon, height, onClose)
    local panel = CreateFrame("Frame", nil, window)
    panel:SetWidth(width)
    panel:EnableMouse(true)
    panel:Hide()
    if Kit.Theme() == "classic" then
        Framed(panel, "dialog", C_WINDOW)
    else
        Skin(panel, C_WINDOW, C_EDGE_STRONG)
    end
    panel.title = Kit.Header(panel, title, icon, height)
    panel.close = Kit.CloseButton(panel, onClose)
    panels[window] = panel
    panel:SetScript("OnShow", function() Fit(window) end)
    panel:SetScript("OnHide", function() Fit(window) end)
    Kit.TitleBefore(panel.title, panel.close)
    function panel:Dock()
        Refit(window, true)
    end
    return panel
end

-- A tab of the header: gold with a line under it when it is the one shown
-- (`button.on`), white under the mouse, grey otherwise; a classic tab shows
-- the game's open tab when it is the one shown.
local function PaintTab(button, hover)
    local color = button.on and C_GOLD or hover and C_TEXT or C_MUTED
    button.text:SetTextColor(color[1], color[2], color[3])
    if button.look then
        for index = 1, 3 do
            SetShown(button.face[index], not button.on)
            SetShown(button.faceOn[index], button.on)
        end
    else
        SetShown(button.underline, button.on)
    end
end
Kit.PaintTab = PaintTab

-- One tab in a header `height` pixels tall, `x` pixels from its left edge.
-- Returns the tab and its width; the caller sets `on` and paints it.
function Kit.Tab(parent, text, x, height, onClick)
    local button = CreateFrame("Button", nil, parent)
    button.text = Text(button, "GameFontNormal", C_MUTED)
    button.text:SetPoint("CENTER", 0, -1)
    button.text:SetText(text)
    local width = (button.text:GetStringWidth() or 60) + 26
    button:SetSize(width, height - 2)
    button:SetPoint("TOPLEFT", x, -2)
    if Kit.Theme() == "classic" then
        -- The options window's tabs, 24 tall on the header's rule, the open
        -- one 3 lower (cut and placed as Ace's tab groups do, see Theme.lua).
        button.look = "tab"
        button.face = Slice(button, "BORDER", "tab", 128, 1, { 0, 128, 0, 1 }, 20, 16, 24, 0)
        button.faceOn = Slice(button, "BORDER", "tabOn", 128, 1, { 0, 128, 0, 1 }, 20, 16, 24, -3)
        local light = button:CreateTexture(nil, "HIGHLIGHT")
        Art(light, "tabLight")
        light:SetPoint("BOTTOMLEFT", 10, 0)
        light:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", -10, 20)
        Glow(light)
        button.text:ClearAllPoints()
        button.text:SetPoint("CENTER", button, "BOTTOM", 0, 10)
    else
        button.underline = button:CreateTexture(nil, "OVERLAY")
        Color(button.underline, C_GOLD)
        button.underline:SetPoint("BOTTOMLEFT", 4, -1)
        button.underline:SetPoint("BOTTOMRIGHT", -4, -1)
        button.underline:SetHeight(2)
    end
    button:SetScript("OnClick", onClick)
    button:SetScript("OnEnter", function(self) PaintTab(self, true) end)
    button:SetScript("OnLeave", function(self) PaintTab(self, false) end)
    return button, width
end

-- Lays header tabs `tabs` (Kit.Tab's, in order) out after the title of
-- `frame` (frame.title, Kit.Header's), 28 pixels past its text: the shown
-- ones only, 2 pixels apart. Paints each, gold the one whose `on` is set.
function Kit.PlaceTabs(frame, tabs)
    local x = TITLE_X + (frame.title:GetStringWidth() or 80) + 28
    for _, tab in ipairs(tabs) do
        if tab:IsShown() then
            tab:ClearAllPoints()
            tab:SetPoint("TOPLEFT", x, -2)
            x = x + tab:GetWidth() + 2
        end
        PaintTab(tab, false)
    end
end

-- The status bar along the bottom of a window, `height` pixels tall: a gold
-- dot and a line of grey text on the left, a red notice on the right. The
-- line is as wide as `frame` is now, less 64; it is cut at that width, or
-- with `wrap` wraps onto a second line (a bar Kit.FOOTER_TALL tall has room
-- for two) and is cut with "..." at the end of that, the dot beside its
-- first line, which an empty line takes down with it. Returns the dot, the
-- line and the notice; the caller fills them.
function Kit.StatusBar(frame, height, wrap)
    local footer = frame:CreateTexture(nil, "BORDER")
    Color(footer, C_HEADER)
    footer:SetPoint("BOTTOMLEFT", 1, 1)
    footer:SetPoint("BOTTOMRIGHT", -1, 1)
    footer:SetHeight(height - 1)
    local rule = frame:CreateTexture(nil, "ARTWORK")
    if frame.look then
        Divider(rule, "BOTTOM", 1, height)
    else
        Color(rule, C_EDGE)
        rule:SetPoint("BOTTOMLEFT", 1, height)
        rule:SetPoint("BOTTOMRIGHT", -1, height)
        rule:SetHeight(1)
    end
    local dot = frame:CreateTexture(nil, "ARTWORK")
    Color(dot, C_GOLD)
    dot:SetSize(4, 4)
    local notice = Text(frame, "GameFontHighlightSmall", C_EMPTY)
    notice:SetPoint("BOTTOMRIGHT", -20, 9)
    local line = Text(frame, "GameFontHighlightSmall", C_MUTED)
    line:SetPoint("BOTTOMLEFT", 32, 9)
    line:SetWidth(frame:GetWidth() - 64)
    line:SetJustifyH("LEFT")
    line:SetWordWrap(wrap and true or false)
    if wrap then
        -- (the line grows upward from the bottom: two lines stay under the
        -- bar's rule. SetMaxLines: not tested in game)
        if line.SetMaxLines then
            line:SetMaxLines(2)
        end
        dot:SetPoint("TOPLEFT", line, "TOPLEFT", -12, -5)
    else
        dot:SetPoint("BOTTOMLEFT", 20, 12)
    end
    return dot, line, notice
end

-- The shell of a Tibo window: Kit.Window(name, width, height) with its
-- header (Kit.HEADER tall, `icon` and `title`), its close button and its
-- status bar: with `status` true one line, Kit.FOOTER tall; with "tall"
-- two, wrapping, Kit.FOOTER_TALL tall; none otherwise. `options`: { width,
-- height, title, icon, strata, status, onClose, place }; `strata` replaces
-- the window's MEDIUM, `onClose` the close button's hiding the window,
-- `place` is where it opens until the player drags it (as Kit.Window's).
-- It starts hidden. Returns the window with `title` (the header's text,
-- ended before the close button: an addon with more header controls calls
-- Kit.TitleBefore with the leftmost), `close` and, with a status bar,
-- `statusDot`, `statusLine` and `statusNotice`.
function Kit.Shell(name, options)
    local frame = Kit.Window(name, options.width, options.height, options.place)
    if options.strata then
        frame:SetFrameStrata(options.strata)
    end
    frame:Hide()
    frame.title = Kit.Header(frame, options.title, options.icon, HEADER)
    frame.close = Kit.CloseButton(frame, options.onClose)
    Kit.TitleBefore(frame.title, frame.close)
    -- (the bar's line is as wide as the window is now)
    if options.status == true then
        frame.statusDot, frame.statusLine, frame.statusNotice = Kit.StatusBar(frame, FOOTER)
    elseif options.status == "tall" then
        frame.statusDot, frame.statusLine, frame.statusNotice = Kit.StatusBar(frame, FOOTER_TALL, true)
    end
    return frame
end

-- A window of text for the player to copy: Kit.Shell(name, options) with
-- `options` as Kit.Shell's but `status` (`width` 520, `height` 346 and
-- `strata` DIALOG unless given), a line of help under the header and, under
-- that, the text in a scrolling edit box as tall as the text. It starts
-- hidden. window:ShowText(text, title, help) puts `text` in it, all of it
-- selected for Ctrl+C, and `title` and `help` when given (the ones shown
-- before otherwise), and shows the window, or refreshes it when it is open.
-- What is typed into the box gives way to the text, and Escape in it closes
-- the window. The box takes the focus only out of a fight, and lets go of
-- it as one starts. Returns the window, with `help`, `scroll`, `edit` and
-- `measure` (a hidden copy of the text, the game's measure of its height).
function Kit.TextWindow(name, options)
    local width = options.width or 520
    local frame = Kit.Shell(name, { width = width, height = options.height or 346, title = options.title or "",
        icon = options.icon, strata = options.strata or "DIALOG", place = options.place, onClose = options.onClose })
    frame.help = Text(frame, "GameFontNormalSmall", C_MUTED)
    frame.help:SetPoint("TOPLEFT", 14, -(HEADER + 6))
    frame.help:SetPoint("TOPRIGHT", -14, -(HEADER + 6))
    frame.help:SetJustifyH("LEFT")
    frame.scroll = Kit.Scroll(frame, 60)
    frame.scroll:SetPoint("TOPLEFT", 14, -(HEADER + 52))
    frame.scroll:SetPoint("BOTTOMRIGHT", -24, 14)
    local inner = width - 60 -- (clear of the scroll bar)
    frame.scroll.content:SetWidth(inner)
    local edit = CreateFrame("EditBox", nil, frame.scroll.content)
    edit:SetMultiLine(true)
    edit:SetFontObject("ChatFontSmall")
    edit:SetPoint("TOPLEFT")
    edit:SetWidth(inner)
    edit:SetAutoFocus(false)
    edit:SetScript("OnEscapePressed", function() frame:Hide() end)
    edit:SetScript("OnTextChanged", function(self, typed)
        if typed then
            self:SetText(frame.copyText or "")
            self:HighlightText()
        end
    end)
    -- A focused edit box swallows every key: never keep it into a fight.
    edit:RegisterEvent("PLAYER_REGEN_DISABLED")
    edit:SetScript("OnEvent", function(self) self:ClearFocus() end)
    edit:SetScript("OnEditFocusGained", function(self)
        if InCombatLockdown() then
            self:ClearFocus()
        end
    end)
    frame.edit = edit
    frame.measure = frame.scroll.content:CreateFontString(nil, "OVERLAY", "ChatFontSmall")
    frame.measure:SetWidth(inner)
    frame.measure:SetAlpha(0)
    function frame:ShowText(text, title, help)
        if title then
            self.title:SetText(title)
        end
        if help then
            self.help:SetText(help)
        end
        self.copyText = text
        self.edit:SetText(text)
        self.measure:SetText(text)
        local height = (self.measure:GetStringHeight() or 0) + 8
        self.edit:SetHeight(height)
        self.scroll:Fit(height)
        self:Show()
        self.edit:SetFocus()
        self.edit:HighlightText()
    end
    return frame
end
