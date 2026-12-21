-- TiboKit window parts: the window frame, which fits the screen and opens
-- where the player left it; the whole shell of a Tibo window (Kit.Shell);
-- its header, its title kept clear of the header's controls
-- (Kit.TitleBefore), close button, header tabs and their places
-- (Kit.PlaceTabs), the panel docked beside it and the status bar along its
-- bottom; the size of a window that opts in to it, its base size or one
-- taken from the screen, changed by the player with a grip in its corner,
-- on both axes; a window of text to copy, itself resizable
-- (Kit.TextWindow); /tibo scale, how big every window is, and /tibo theme,
-- how every window is drawn (Theme.lua), which the player sets through
-- Kit.ChooseTheme, with the game's dialog offering to reload the interface;
-- and the language of every Tibo addon's texts (Kit.Language), among
-- Kit.LANGUAGES, set through Kit.ChooseLanguage with a dialog of the same
-- kind, the kit's own texts
-- (Locale.lua) filled again in it once TiboKitDB is read.
--
-- Account-wide, in TiboKitDB (the kit's SavedVariables; its other keys are
-- Theme.lua's, Rested.lua's and Check.lua's):
--   scale = how big every Tibo window is drawn, in percent, 70 to 150
--     (nil: 100)
--   windows[name] = { point, relativePoint, x, y }: where the player left
--     the window of global name `name`, anchored to UIParent; x and y are in
--     the screen's units (UIParent's), GetPoint()'s offsets times the
--     window's scale, so the place holds whatever the scale is
--   sizes[name] = { width, height }: the size the player gave the resizable
--     window of global name `name` with its grip, in the window's own units
--     (before its scale); nil while it takes its base or automatic size
--   language = a code of Kit.LANGUAGES ("enUS", "esES"): the language every
--     Tibo addon shows its texts in (nil: the client's)
-- License: GPL-3.0-or-later.
local Kit = TiboKit
local L, FillTexts = select(2, ...).L, select(2, ...).FillTexts
local Color, Text, Skin, Shadow, Fade = Kit.Color, Kit.Text, Kit.Skin, Kit.Shadow, Kit.Fade
local Art, Glow, Framed, Divider, Slice = Kit.Art, Kit.Glow, Kit.Framed, Kit.Divider, Kit.Slice
local ShowTip, HideTip = Kit.ShowTip, Kit.HideTip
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
local AUTO_SHARE = 0.65 -- of the room on the screen: a resizable window's own size

-- Every kit window, its docked side panel, and the ones being fitted.
local windows = setmetatable({}, { __mode = "k" })
local panels = setmetatable({}, { __mode = "k" })
local fitting = setmetatable({}, { __mode = "k" })
local unplaced = setmetatable({}, { __mode = "k" }) -- made before TiboKitDB
local resizes = setmetatable({}, { __mode = "k" }) -- a resizable window's bounds and state
local sizing = setmetatable({}, { __mode = "k" }) -- the ones the player is resizing (their state)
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

-- The size the player gave resizable window `frame`, as saved: { width,
-- height }, or nil.
local function SavedSize(frame)
    local saved = Saved()
    local size = saved and type(saved.sizes) == "table" and saved.sizes[frame:GetName()]
    if type(size) == "table" and type(size[1]) == "number" and type(size[2]) == "number" and size[1] > 0
        and size[2] > 0 then
        return size
    end
end

-- Keeps `width` by `height` as the size of `frame`, a resizable window;
-- without them, forgets it.
local function SaveSize(frame, width, height)
    local saved, name = Store(), frame:GetName()
    if not (saved and name) or not width and type(saved.sizes) ~= "table" then
        return
    end
    if type(saved.sizes) ~= "table" then
        saved.sizes = {}
    end
    saved.sizes[name] = width and { width, height } or nil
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

-- The size of a resizable window --------------------------------------------

local function Clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

-- The widest and tallest `frame` may be, in its own units, to fit the screen
-- at `scale` with Kit.MARGIN free on every side (the room Kit.FitScale
-- leaves), its docked side panel and gap taken off while `docked`. Nil
-- without the screen's size.
local function Room(frame, scale, docked)
    local screenWidth, screenHeight = UIParent:GetWidth(), UIParent:GetHeight()
    if not (screenWidth and screenHeight) then
        return nil
    end
    local extra = docked and (panels[frame]:GetWidth() or 0) + PANEL_GAP or 0
    return math.floor((screenWidth - 2 * MARGIN) / scale - extra), math.floor((screenHeight - 2 * MARGIN) / scale)
end

-- The size resizable window `frame` takes, in its own units: the one the
-- player saved, or else its base size, where its `auto` axes take
-- AUTO_SHARE of the screen at the player's scale instead (its docked side
-- panel and gap taken off while `docked`), rounded, never under the base;
-- kept within its bounds, then made smaller, toward its minimum, where the
-- screen has no room for it (Room). Only at its minimum does Refit shrink
-- its scale. What is saved is left as it is. Nil without the screen's size.
local function SizeFor(frame, docked)
    local state, scale = resizes[frame], Kit.WindowScale()
    local roomWidth, roomHeight = Room(frame, scale, docked)
    if not roomWidth then
        return nil
    end
    local width, height
    local saved = SavedSize(frame)
    if saved then
        width, height = saved[1], saved[2]
    else
        width, height = state.width, state.height
        if state.auto == true or state.auto == "width" then
            local extra = docked and (panels[frame]:GetWidth() or 0) + PANEL_GAP or 0
            width = math.max(width, math.floor(AUTO_SHARE * (UIParent:GetWidth() / scale - extra) + 0.5))
        end
        if state.auto == true or state.auto == "height" then
            height = math.max(height, math.floor(AUTO_SHARE * UIParent:GetHeight() / scale + 0.5))
        end
    end
    width = math.max(state.minWidth, math.min(Clamp(width, state.minWidth, state.maxWidth), roomWidth))
    height = math.max(state.minHeight, math.min(Clamp(height, state.minHeight, state.maxHeight), roomHeight))
    return width, height
end

-- Lays resizable window `frame` out at the size it has: the status bar's
-- line as wide as the window when its width changed (a width its addon gave
-- the line stands until then, when onResize follows), then its addon's
-- onResize(frame, width, height). The addon is not told before the window
-- first shows (it is still building it then), nor of a size it was told
-- last, unless `always`.
local function Relayout(frame, always)
    local state = resizes[frame]
    local width, height = frame:GetWidth(), frame:GetHeight()
    state.pending = nil
    if frame.statusLine and width ~= state.lineWidth then
        state.lineWidth = width
        frame.statusLine:SetWidth(width - 64)
    end
    if not state.shown or (not always and width == state.toldWidth and height == state.toldHeight) then
        return
    end
    state.toldWidth, state.toldHeight = width, height
    if state.onResize then
        state.onResize(frame, width, height)
    end
end

-- Sets `width` by `height` as the base size of a resizable window (its
-- `state`), and its bounds from those its addon gave (`state.given`): each
-- defaults to the base, and none leaves the base out.
local function SetBase(state, width, height)
    local given = state.given
    state.width, state.height = width, height
    state.minWidth = math.min(given.minWidth or width, width)
    state.minHeight = math.min(given.minHeight or height, height)
    state.maxWidth = math.max(given.maxWidth or width, width)
    state.maxHeight = math.max(given.maxHeight or height, height)
end

-- Gives resizable window `frame` the size SizeFor says, and lays it out.
local function AutoSize(frame, docked)
    local width, height = SizeFor(frame, docked)
    if width and (width ~= frame:GetWidth() or height ~= frame:GetHeight()) then
        fitting[frame] = true -- (its OnSizeChanged leaves the fitting to the caller, Refit)
        frame:SetSize(width, height)
        fitting[frame] = nil
    end
    Relayout(frame)
end

-- Fitting the window ----------------------------------------------------------

-- Sets `frame`'s scale to fit the screen at the player's scale, counting
-- its docked side panel while that is shown, or with `panelShown` while it
-- is about to be, and then docks that panel again (PlacePanel). The window
-- stays where it is on the screen, unless the panel needs it to move. A
-- resizable window first takes its size (AutoSize); nothing of it changes
-- while the player resizes it.
local function Refit(frame, panelShown)
    if sizing[frame] then
        return
    end
    local panel = panels[frame]
    local docked = panel and (panelShown or panel:IsShown())
    if resizes[frame] and not fitting[frame] then
        AutoSize(frame, docked)
    end
    local width, height = frame:GetWidth(), frame:GetHeight()
    local screenWidth, screenHeight = UIParent:GetWidth(), UIParent:GetHeight()
    if fitting[frame] or not (width and height and screenWidth and screenHeight and width > 0 and height > 0) then
        return
    end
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
    function() return L["how big every Tibo window is drawn, in percent; a window shrinks further when the screen"
        .. " has no room for it"] end,
    function(rest)
        if rest ~= "" and not Kit.SetWindowScale(rest) then
            print(L["TiboKit: /tibo scale <70-150> sets how big every Tibo window is drawn, in percent"])
            return
        end
        print(L["TiboKit: Tibo windows are drawn at %d%%"]:format(math.floor(Kit.WindowScale() * 100 + 0.5)))
    end)

-- The dialogs offering to reload, after a theme and after a language change
-- (their keys in StaticPopupDialogs): apart, so that each goes on its own.
local THEME_DIALOG, LANGUAGE_DIALOG = "TIBOKIT_THEME_RELOAD", "TIBOKIT_LANGUAGE_RELOAD"

-- Says the theme in chat; with `reload`, that a window opened before
-- changes after /reload.
local function SayTheme(reload)
    local name = Kit.Theme() == "classic" and L["classic"] or L["dark"]
    print(L["TiboKit: Tibo windows are drawn in the %s theme"]:format(name)
        .. (reload and L["; a window opened before changes after /reload"] or ""))
end

-- The game's dialog `dialog` offering to reload the interface, saying
-- `text`: "Reload now" reloads, "Later" and Esc only close it. False when
-- it could not show, and in
-- combat, where it is not offered. As Hekili Forever's on this client
-- (Hekili/Options/Options.lua:4027-4036): shown only out of combat, and
-- ReloadUI called straight from OnAccept (a call put off with a timer is
-- blocked there); ForeverLevelingBiS/Widgets.lua:3024 finds a call from an
-- addon blocked, and runs /reload from a secure button instead. Not tested
-- in game: the dialog and its reload.
local function AskReload(dialog, text)
    if not (type(StaticPopupDialogs) == "table" and StaticPopup_Show and ReloadUI) then
        return false
    end
    if InCombatLockdown and InCombatLockdown() then
        return false
    end
    StaticPopupDialogs[dialog] = {
        text = text,
        button1 = L["Reload now"], button2 = L["Later"],
        OnAccept = function() ReloadUI() end,
        timeout = 0, whileDead = true, hideOnEscape = true,
        preferredIndex = 3, -- (the third popup, as Hekili's: the game's own dialogs keep the first ones untainted)
    }
    return StaticPopup_Show(dialog) ~= nil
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
            StaticPopup_Hide(THEME_DIALOG)
        end
    elseif name ~= before
        and not AskReload(THEME_DIALOG, L["Tibo windows show the new theme after the interface reloads."]) then
        SayTheme(true)
        return true, true
    end
    return true
end

Kit.AddCommand("theme", "[dark|classic]",
    function() return L["how every Tibo window is drawn: dark, or classic as the game's own windows"] end,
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

-- The language ----------------------------------------------------------------

-- The languages the player may choose for every Tibo addon's texts, in the
-- order the look card lists them after Automatic: a GetLocale() code and
-- the language's name in itself, shown as it is. With none chosen the texts
-- follow the client's. A language added here needs its texts in the addons'
-- Locale.lua files.
Kit.LANGUAGES = { { code = "enUS", name = "English" }, { code = "esES", name = "Español" } }
local LANGUAGES = {} -- [code] = true
for _, language in ipairs(Kit.LANGUAGES) do
    LANGUAGES[language.code] = true
end
local builtLanguage -- this session's: set when the game has read TiboKitDB

-- A language as the texts tell it apart: esMX's are esES's.
local function TextsOf(code)
    return code == "esMX" and "esES" or code
end

-- The language the Tibo addons show their texts in, a GetLocale() code: the
-- player's choice in TiboKitDB, else the client's (GetLocale()). Fixed for
-- the session once the game has read TiboKitDB, as the texts shown are: a
-- choice made after shows after a reload. The second value is the choice
-- as saved now: "enUS", "esES", or nil for automatic. An addon reads it
-- from its Locale.lua as its files load: the game reads a dependency's
-- saved variables before a dependent's files run (the kit's ADDON_LOADED
-- comes first, see the events below). Not tested in game.
function Kit.Language()
    local saved = Saved()
    local chosen = saved and LANGUAGES[saved.language] and saved.language or nil
    return builtLanguage or chosen or (GetLocale and GetLocale()) or "enUS", chosen
end

-- Sets the language of every Tibo addon's texts as the player chose it (the
-- look card): "enUS", "esES", or nil to follow the client's, kept in
-- TiboKitDB. The texts shown this session stay as they are, so a choice
-- away from this session's language (Kit.Language()) asks to reload the
-- interface in the game's dialog, as Kit.ChooseTheme does; back to it,
-- nothing is asked and the dialog goes. Without the dialog, or in combat,
-- nothing is said: the look card's help says it shows after a reload.
-- False, and nothing changed, for another code or before the game has
-- read TiboKitDB.
function Kit.ChooseLanguage(code)
    if code ~= nil and not LANGUAGES[code] then
        return false
    end
    local saved = Store()
    if not saved then
        return false
    end
    local _, before = Kit.Language()
    saved.language = code
    if TextsOf(code or (GetLocale and GetLocale()) or "enUS") == TextsOf(Kit.Language()) then
        if StaticPopup_Hide then
            StaticPopup_Hide(LANGUAGE_DIALOG)
        end
    elseif code ~= before then
        AskReload(LANGUAGE_DIALOG, L["Tibo addons show the new language after the interface reloads."])
    end
    return true
end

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
        if not builtLanguage then
            -- The session's language, and the kit's texts in it (Locale.lua
            -- could only know the client's).
            builtLanguage = (Kit.Language())
            FillTexts(builtLanguage)
        end
    end
end)

-- The resize grip -------------------------------------------------------------

-- Draws resize grip `grip`: in classic the game's grabber, pressed while the
-- player resizes (its light is the game's, under the mouse); in dark its
-- dots, gold under the mouse and while the player resizes, grey otherwise.
local function PaintGrip(grip)
    local held = sizing[grip.window] ~= nil
    if grip.look then
        Art(grip.art, held and "gripDown" or "grip")
    else
        for _, dot in ipairs(grip.dots) do
            Color(dot, (held or grip.hover) and C_GOLD or C_MUTED)
        end
    end
end

-- The grip's OnUpdate while the player resizes its window: lays the window
-- out, once a frame at most (its OnSizeChanged only marks it).
local function FlushSizing(grip)
    local state = sizing[grip.window]
    if state and state.pending then
        Relayout(grip.window)
    end
end

-- The player presses the grip of `frame`: the window is held by its top
-- left corner, one point to UIParent, so the corner under the mouse is the
-- one that moves, and sized from its bottom right corner within its bounds
-- and the room on the screen at the player's scale (Room, as SizeFor); its
-- scale holds until the grip is let go. Not tested in game, where
-- LFGForever/core/window.lua:551-566 holds its window the same way before
-- StartSizing and ForeverDungeonRoutes/Window.lua:1427 sizes from that
-- corner: the anchor StartSizing leaves, whether SetResizeBounds counts in
-- the window's own units or the screen's, and sizing against
-- SetClampedToScreen.
local function StartResize(frame)
    local state = resizes[frame]
    local left, top = frame:GetLeft(), frame:GetTop()
    if sizing[frame] or not (left and top) then
        return
    end
    local panel = panels[frame]
    local roomWidth, roomHeight = Room(frame, Kit.WindowScale(), panel and panel:IsShown())
    if not roomWidth then
        return
    end
    state.boundWidth = math.max(state.minWidth, math.min(state.maxWidth, roomWidth))
    state.boundHeight = math.max(state.minHeight, math.min(state.maxHeight, roomHeight))
    state.startWidth, state.startHeight = frame:GetWidth(), frame:GetHeight()
    state.anchor = frame:GetNumPoints() == 1 and { frame:GetPoint() } or nil
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    frame:SetResizeBounds(state.minWidth, state.minHeight, state.boundWidth, state.boundHeight)
    sizing[frame] = state
    HideTip(state.grip)
    PaintGrip(state.grip)
    state.grip:SetScript("OnUpdate", FlushSizing)
    frame:StartSizing("BOTTOMRIGHT")
end

-- The player lets go of the grip of `frame` (or, with `discard`, the size is
-- about to be forgotten). A size that changed is kept within the bounds,
-- rounded and saved; the window held by one point to UIParent, laid out,
-- fitted with its side panel docked again, and its place saved. When the
-- size did not change, or with `discard`, nothing is saved and the window
-- goes back to the size and anchor it had.
local function StopResize(frame, discard)
    local state = sizing[frame]
    if not state then
        return
    end
    state.stop(frame)
    sizing[frame] = nil
    state.grip:SetScript("OnUpdate", nil)
    local width = math.floor(Clamp(frame:GetWidth() or 0, state.minWidth, state.boundWidth) + 0.5)
    local height = math.floor(Clamp(frame:GetHeight() or 0, state.minHeight, state.boundHeight) + 0.5)
    local changed = not discard and (math.abs(width - state.startWidth) >= 0.5
        or math.abs(height - state.startHeight) >= 0.5)
    if not changed then
        width, height = state.startWidth, state.startHeight
    end
    if width ~= frame:GetWidth() or height ~= frame:GetHeight() then
        fitting[frame] = true
        frame:SetSize(width, height)
        fitting[frame] = nil
    end
    PaintGrip(state.grip)
    if not changed then
        local at = state.anchor
        if at then
            frame:ClearAllPoints()
            frame:SetPoint(at[1], at[2] or UIParent, at[3], at[4], at[5])
        end
        Relayout(frame)
        return
    end
    -- (not GetPoint after sizing: the anchor is taken from the edges)
    local left, top = frame:GetLeft(), frame:GetTop()
    if left and top then
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end
    SaveSize(frame, width, height)
    Relayout(frame, true)
    Refit(frame)
    SavePlace(frame)
end

-- A double click on the grip of `frame` forgets the size the player gave it:
-- it takes its base or automatic size again (SizeFor). A resizing still
-- held when it comes is dropped. Not tested in game: OnDoubleClick on a grip, as
-- OpenMap/Map/Panel.lua:1788 resets its size, and its order with the
-- OnMouseDown and OnMouseUp of the two clicks.
local function ResetSize(frame)
    StopResize(frame, true)
    SaveSize(frame, nil)
    Refit(frame)
end

-- The grip in the bottom right corner of resizable window `frame`, over
-- what the addon puts there: in classic the game's chat grabber, 16 square
-- and 6 in (inside the dialog border), in dark a triangle of six dots, 14
-- square and 2 in. Its tip says it drags and that a double click goes back
-- to the default size.
local function Grip(frame)
    local grip = CreateFrame("Button", nil, frame)
    grip.window = frame
    grip:SetFrameLevel(frame:GetFrameLevel() + 10)
    grip.tipTitle, grip.tipText = L["Drag: resize"], L["Double-click: default size"]
    if Kit.Theme() == "classic" then
        grip.look = "grip"
        grip:SetSize(16, 16)
        grip:SetPoint("BOTTOMRIGHT", -6, 6)
        grip.art = grip:CreateTexture(nil, "ARTWORK")
        grip.art:SetAllPoints()
        local light = grip:CreateTexture(nil, "HIGHLIGHT")
        light:SetAllPoints()
        Art(light, "gripLight")
        Glow(light)
    else
        grip:SetSize(14, 14)
        grip:SetPoint("BOTTOMRIGHT", -2, 2)
        grip.dots = {}
        for row = 0, 2 do
            for column = 0, 2 - row do
                local dot = grip:CreateTexture(nil, "OVERLAY")
                dot:SetSize(2, 2)
                dot:SetPoint("BOTTOMRIGHT", -(2 + 4 * column), 2 + 4 * row)
                grip.dots[#grip.dots + 1] = dot
            end
        end
    end
    PaintGrip(grip)
    grip:SetScript("OnEnter", function(self)
        self.hover = true
        PaintGrip(self)
        ShowTip(self)
    end)
    grip:SetScript("OnLeave", function(self)
        self.hover = nil
        PaintGrip(self)
        HideTip(self)
    end)
    grip:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then
            StartResize(frame)
        end
    end)
    grip:SetScript("OnMouseUp", function() StopResize(frame) end)
    grip:SetScript("OnDoubleClick", function(_, button)
        if button == "LeftButton" then
            ResetSize(frame)
        end
    end)
    return grip
end

-- OnSizeChanged of a resizable window: while the player resizes it, only
-- marked for the grip's next OnUpdate (FlushSizing); else fitted, as any
-- window.
local function SizeChanged(frame)
    local state = sizing[frame]
    if state then
        state.pending = true
    else
        Fit(frame)
    end
end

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
--
-- With `resize` ({ minWidth, minHeight, maxWidth, maxHeight, auto,
-- onResize }) the window's size is the kit's: `width` and `height` are its
-- base size, each bound defaults to it (an axis left out is fixed; a
-- maximum past any screen, such as 4000, leaves the limit to the room on
-- the screen), and the addon never sets the size itself. Until the player
-- resizes it, it takes its base size; with `auto` (true, "width" or
-- "height") those axes take AUTO_SHARE (65%) of the room on the screen at
-- the player's scale instead, a docked side panel's width and gap taken
-- off, never under the base. Within its bounds, a size that does not fit
-- the screen with Kit.MARGIN free on every side shrinks toward its minimum
-- first, and only there does the scale shrink. Taken as it is made, as it
-- shows, when the screen, the scale or its side panel changes, never while
-- the player resizes it. frame:SetBaseSize(width, height) changes the base
-- (a window sized to its content), and sizes it again. A grip in its
-- bottom right corner (frame.grip) resizes it on both axes from that
-- corner, its top left corner held; the size is saved when it changed
-- (TiboKitDB.sizes), and still kept within the bounds and the screen
-- without overwriting it; a double click on the grip forgets it, back to
-- the size it takes without one. The window has its size as it is made, so
-- the addon builds its content from frame:GetWidth() and GetHeight(), not from
-- `width` and `height`, or lays it out only in onResize(frame, width,
-- height), in the window's own units: called once as the window first shows
-- (not while the addon builds it: a window made shown, as Kit.Window's are,
-- is told when it next shows), at most once a frame while the player
-- resizes it, as the player lets go, and whenever the kit gives it another
-- size.
function Kit.Window(name, width, height, place, resize)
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
    local state
    if resize then
        state = { stop = stop, onResize = resize.onResize, auto = resize.auto,
            given = { minWidth = tonumber(resize.minWidth), minHeight = tonumber(resize.minHeight),
                maxWidth = tonumber(resize.maxWidth), maxHeight = tonumber(resize.maxHeight) } }
        SetBase(state, width, height)
        resizes[frame] = state
        -- (both called on this client by LFGForever/core/window.lua:1010-1011,
        -- the bounds with their maximums as by
        -- Sparkles_Forever/UI/Options.lua:912 behind a guard; how they hold:
        -- not tested in game, see StartResize, and the kit clamps too)
        frame:SetResizable(true)
        frame:SetResizeBounds(state.minWidth, state.minHeight, state.maxWidth, state.maxHeight)
    end
    function frame:StopMovingOrSizing()
        stop(self)
        local panel = panels[self]
        if panel and panel:IsShown() then
            PlacePanel(self, panel)
        end
        SavePlace(self)
    end
    frame.Fit, frame.SavePlace = Fit, SavePlace
    if state then
        function frame:SetBaseSize(baseWidth, baseHeight)
            SetBase(state, baseWidth, baseHeight)
            Refit(self)
        end
    end
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetScript("OnShow", function(self)
        if unplaced[self] and Saved() then
            unplaced[self] = nil
            Place(self)
        end
        if state then
            StopResize(self) -- (hidden while held, its grip may miss the mouse let go: not tested in game)
            state.shown = true
        end
        Fit(self)
        if state then
            Relayout(self)
        end
        self.fade = 0
        self:SetAlpha(0)
        self:SetScript("OnUpdate", FadeIn)
    end)
    frame:SetScript("OnSizeChanged", state and SizeChanged or Fit)
    tinsert(UISpecialFrames, name) -- Esc closes it
    if Kit.Theme() == "classic" then
        Framed(frame, "dialog", C_WINDOW)
    else
        Skin(frame, C_WINDOW, C_EDGE_STRONG)
    end
    if state then
        state.grip = Grip(frame)
        frame.grip = state.grip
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
-- height, title, icon, strata, status, onClose, place, resize }; `strata`
-- replaces the window's MEDIUM, `onClose` the close button's hiding the
-- window, `place` is where it opens until the player drags it and `resize`
-- makes it resizable (both as Kit.Window's). On a resizable shell the kit
-- keeps the status bar's line as wide as the window, setting it again only
-- when the window's width changes (a width its addon gives the line stands
-- until then), and its notice clear of the grip.
-- It starts hidden. Returns the window with `title` (the header's text,
-- ended before the close button: an addon with more header controls calls
-- Kit.TitleBefore with the leftmost), `close` and, with a status bar,
-- `statusDot`, `statusLine` and `statusNotice`.
function Kit.Shell(name, options)
    local frame = Kit.Window(name, options.width, options.height, options.place, options.resize)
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
    if frame.grip and frame.statusNotice then
        frame.statusNotice:ClearAllPoints()
        frame.statusNotice:SetPoint("BOTTOMRIGHT", -28, 9)
        resizes[frame].lineWidth = frame:GetWidth() -- (the width the bar's line was made for)
    end
    return frame
end

-- A window of text for the player to copy: Kit.Shell(name, options) with
-- `options` as Kit.Shell's but `status` and `resize` (`width` 520, `height`
-- 346 and `strata` DIALOG unless given), a line of help under the header
-- and, under that, the text in a scrolling edit box as tall as the text. It
-- starts hidden, at its base size `width` by `height` until the player
-- resizes it with its grip, on both axes, down to TEXT_MIN_WIDTH by
-- TEXT_MIN_HEIGHT: the text wraps to the width and scrolls in the height.
-- window:ShowText(text, title, help) puts `text` in it, all of it selected
-- for Ctrl+C, and `title` and `help` when given (the ones shown before
-- otherwise), and shows the window, or refreshes it when it is open.
-- What is typed into the box gives way to the text, and Escape in it closes
-- the window. The box takes the focus only out of a fight, and lets go of
-- it as one starts. Returns the window, with `help`, `scroll`, `edit` and
-- `measure` (a hidden copy of the text, the game's measure of its height).
local TEXT_MIN_WIDTH, TEXT_MIN_HEIGHT = 520, 220 -- the longest help in three lines, and a few of text
local TEXT_MAX = 4000 -- past any screen: the room on it is the limit
function Kit.TextWindow(name, options)
    local frame
    -- The box, its measure and the scroll at the window's width and height:
    -- the box clear of the scroll bar, as tall as the text. Not tested in
    -- game: GetStringHeight answering the new wrap right after SetWidth.
    local function Layout()
        local inner = frame:GetWidth() - 60
        frame.scroll.content:SetWidth(inner)
        frame.edit:SetWidth(inner)
        frame.measure:SetWidth(inner)
        local height = (frame.measure:GetStringHeight() or 0) + 8
        frame.edit:SetHeight(height)
        frame.scroll:Fit(height)
    end
    frame = Kit.Shell(name, { width = options.width or 520, height = options.height or 346,
        title = options.title or "", icon = options.icon, strata = options.strata or "DIALOG", place = options.place,
        onClose = options.onClose, resize = { minWidth = TEXT_MIN_WIDTH, minHeight = TEXT_MIN_HEIGHT,
            maxWidth = TEXT_MAX, maxHeight = TEXT_MAX, onResize = function() Layout() end } })
    frame.help = Text(frame, "GameFontNormalSmall", C_MUTED)
    frame.help:SetPoint("TOPLEFT", 14, -(HEADER + 6))
    frame.help:SetPoint("TOPRIGHT", -14, -(HEADER + 6))
    frame.help:SetJustifyH("LEFT")
    frame.scroll = Kit.Scroll(frame, 60)
    frame.scroll:SetPoint("TOPLEFT", 14, -(HEADER + 52))
    frame.scroll:SetPoint("BOTTOMRIGHT", -24, 22) -- (its bar above the grip's corner)
    local edit = CreateFrame("EditBox", nil, frame.scroll.content)
    edit:SetMultiLine(true)
    edit:SetFontObject("ChatFontSmall")
    edit:SetPoint("TOPLEFT")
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
    frame.measure:SetAlpha(0)
    Layout()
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
        Layout()
        self:Show()
        self.edit:SetFocus()
        self.edit:HighlightText()
    end
    return frame
end
