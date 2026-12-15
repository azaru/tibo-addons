-- The PvP alert module: an enemy player seen nearby, by a nameplate, the
-- target, the mouseover or the focus, sounds a warning, shows a big message
-- mid-screen (a few at once, stacked) and goes on a small list of the enemies
-- seen lately. One alert per player until they have gone unseen for the
-- repeat time; none inside instances and battlegrounds, where the game
-- restricts what addons read (Spy Forever is off there too).
--
-- This client lets no addon read the combat log (registering
-- COMBAT_LOG_EVENT_UNFILTERED is forbidden: Hekili
-- Game/Events/EventFacade.lua:22-24, ThreatPlates Compatibility.lua:31), so
-- only units the game names are seen: nameplates (about 41 yards, enemy plates
-- on in the game's settings) and target, mouseover and focus. Nothing in
-- stealth. A unit's answers may be secret values (issecretvalue): one is
-- never compared or used as a key; a secret answer to a filter means unknown,
-- and nothing is alerted. A secret name can still be shown (SetText), as
-- ThreatPlates shows a plate's (Elements/Name.lua:57).
--
-- Settings, in TiboQoLDB.modules.pvpAlert (Core.lua):
--   enabled = whether the module is on (default true)
--   onlyAttackable = only enemies the player can attack now (and flagged for
--     PvP, when the game says so plainly) (default false)
--   levelsBelow = ignore enemies more than this many levels below the player;
--     0: none ignored (default 0)
--   minutes = how long a player must go unseen to be alerted again
--     (default 5)
--   sound = the sound an alert plays: a key of SOUNDS, or "none" (default
--     "raidWarning"); true and false, from when it was a switch, read as
--     "raidWarning" and "none"
--   message, list = the other two ways to alert (default both true)
--   messages = big messages shown at once, 1 to MESSAGES (default 3)
--   listMax = enemies on the list at most, 1 to LISTED (default 8)
--   listMinutes = how long an enemy stays on the list once unseen (default 5)
--   place = { point, relativePoint, x, y }: where the player dragged the
--     list, anchored to UIParent (nil: LIST_PLACE)
--   messagePlace = { point, relativePoint, x, y }: where the player dragged
--     the big messages, anchored to UIParent, x and y in UIParent's units
--     whatever the messages' scale (nil: MESSAGE_PLACE)
--   messageScale = the big messages' size in percent, 50 to 200 (default 100)
-- Nothing per character; the enemies seen are kept for the session only.
-- License: GPL-3.0-or-later.
local _, ns = ...
local Kit, L = TiboKit, ns.L

local HOLD, FADE = 3, 1.5 -- seconds a big message stays, then fades
local MESSAGES, LISTED = 5, 20 -- the most big messages at once, and enemies on the list, a player may set
local LIST_W, ROW_H, LIST_TOP = 260, 16, 36
local LIST_PLACE = { "TOPRIGHT", "TOPRIGHT", -60, -260 }
local MESSAGE_W, LINE_H = 700, 32
local MESSAGE_PLACE = { "TOP", "CENTER", 0, 240 } -- the newest big message's top, above the screen's centre
-- The made-up enemies the big messages show while being placed: { name,
-- class token, level }, the class named in the game's language when it has
-- the names (LOCALIZED_CLASS_NAMES_MALE: not tested in game).
local SAMPLES = { { "Zedrik", "ROGUE", 58 }, { "Ashveil", "WARLOCK", 59 }, { "Thornwick", "HUNTER", 60 },
    { "Brightwing", "PRIEST", 60 }, { "Coldmoor", "MAGE", 57 } }
local CLASS_NAMES = { ROGUE = "Rogue", WARLOCK = "Warlock", HUNTER = "Hunter", PRIEST = "Priest", MAGE = "Mage" }
-- The sounds to choose from: { key saved, SOUNDKIT key, text }, each listed
-- only when the client has its SOUNDKIT key. As played on this client by:
-- RAID_WARNING RXPGuides Tips.lua:110; ALARM_CLOCK_WARNING_3 and
-- GM_CHAT_WARNING NugComboBar.lua:291-293; MAP_PING ForeverDungeonJournal
-- Systems/RunLogUI.lua:4917; IG_PLAYER_INVITE ForeverLevelingBiS
-- WeightsEditor.lua:275. Not heard in game from this addon.
local SOUNDS = {
    { "raidWarning", "RAID_WARNING", L["Raid warning"] },
    { "alarm", "ALARM_CLOCK_WARNING_3", L["Alarm clock"] },
    { "gmWarning", "GM_CHAT_WARNING", L["GM message"] },
    { "mapPing", "MAP_PING", L["Map ping"] },
    { "invite", "IG_PLAYER_INVITE", L["Invitation"] },
}
-- The units looked at, by event. Nameplate tokens (nameplateN) come with
-- their event: Hekili Game/State/Sources/Nameplates.lua:22-34, RareScanner
-- RSEventHandler.lua:160, QuestieTrace Modules/Trackers/UnitInteraction.lua:249;
-- target and mouseover: QuestieTrace UnitInteraction.lua:251-252, RareScanner
-- RSEventHandler.lua:170-176; focus: ThreatPlates Init.lua:108. Not tested
-- in game.
local UNIT_OF = { PLAYER_TARGET_CHANGED = "target", UPDATE_MOUSEOVER_UNIT = "mouseover",
    PLAYER_FOCUS_CHANGED = "focus" }
local EVENTS = { "NAME_PLATE_UNIT_ADDED", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "PLAYER_FOCUS_CHANGED" }

local module = { key = "pvpAlert", defaults = { enabled = true, onlyAttackable = false, levelsBelow = 0, minutes = 5,
    sound = "raidWarning", message = true, list = true, messages = 3, listMax = 8, listMinutes = 5,
    messageScale = 100 } }
module.title = L["PvP alert"]
module.summary = L["Enemy players nearby"]
module.description = L["Warns you when an enemy player comes near: a sound, a big message and a list of the enemies "
    .. "seen lately. Off in dungeons, raids and battlegrounds."]

local settings, active, placing
local listener, message, list
-- The enemies seen: seen[key] = entry while it is remembered for the repeat
-- time, and `recent`, every entry still remembered or still listed, the
-- newest alerted first. An entry is { key, name (shown only: may be secret),
-- class (the game's name), classToken, level, at = GetTime() last seen,
-- order = its alert's number }.
local seen, recent = {}, {}
local appearances, alerts = 0, 0 -- nameplates shown, to key an enemy whose name and GUID are secret; alerts made
local lines, spare = {}, {} -- the big messages shown, newest first, and hidden ones to use again
local samples = {} -- the lines shown while the big messages are placed

-- The game ----------------------------------------------------------------------

local function Secret(value)
    return type(issecretvalue) == "function" and issecretvalue(value) and true or false
end

-- `fn(...)`'s first answer, or nil; and whether it was secret.
local function Ask(fn, ...)
    if not fn then
        return nil, false
    end
    local ok, value = pcall(fn, ...)
    if not ok then
        return nil, false
    end
    if Secret(value) then
        return nil, true
    end
    return value, false
end

-- Inside a dungeon, raid or battleground. IsInInstance: ThreatPlates
-- Nameplate.lua:1587. Not tested in game.
local function Inside()
    local inside = Ask(IsInInstance)
    return inside and true or false
end

-- Whether the game draws enemy players' nameplates (the CVar
-- nameplateShowEnemies, read as Sparkles Forever reads it, Core/Core.lua:236).
-- Nil when it cannot be read. Not tested in game.
local function PlatesOn()
    local get = C_CVar and C_CVar.GetCVar or GetCVar
    local value = Ask(get, "nameplateShowEnemies")
    if value == nil then
        return nil
    end
    return tostring(value) ~= "0"
end

-- Whether `unit` is an enemy player to alert, by the settings; nil when a
-- filter's answer is secret (unknown). Hostile is UnitIsEnemy (RXPGuides
-- LevelingTracker.lua:131, unguarded): a player hostile to you whether or
-- not you can attack them now, so an enemy not flagged for PvP still counts;
-- UnitCanAttack where the client lacks it. UnitIsPlayer, UnitCanAttack and
-- UnitLevel are plain in combat for Hekili (Game/API/Facade.lua:1411-1434,
-- seen on NPCs); UnitIsPVP may be secret (ThreatPlates
-- Compatibility.lua:222-230). Not tested in game on enemy players.
local function Enemy(unit)
    local isPlayer, secret = Ask(UnitIsPlayer, unit)
    if secret or not isPlayer then
        return nil
    end
    local hostile
    if UnitIsEnemy then
        hostile, secret = Ask(UnitIsEnemy, "player", unit)
    else
        hostile, secret = Ask(UnitCanAttack, "player", unit)
    end
    if secret or not hostile then
        return nil
    end
    if settings.onlyAttackable then
        local attackable
        attackable, secret = Ask(UnitCanAttack, "player", unit)
        if secret or not attackable then
            return nil
        end
        local flagged
        flagged, secret = Ask(UnitIsPVP, unit)
        if UnitIsPVP and not secret and not flagged then
            return nil
        end
    end
    local level
    level, secret = Ask(UnitLevel, unit)
    local below = tonumber(settings.levelsBelow) or 0
    if below > 0 then
        if secret or type(level) ~= "number" then
            return nil
        end
        local mine = Ask(UnitLevel, "player")
        -- -1: too far above to tell (a skull), never ignored
        if level ~= -1 and type(mine) == "number" and mine - level > below then
            return nil
        end
    end
    return true, type(level) == "number" and level or nil
end

-- The key an enemy is remembered by: its GUID, else its name, when plain;
-- else this nameplate's appearance (one alert per appearance), and nil off a
-- nameplate. Also the name to show (perhaps secret).
local function Identify(unit, plate)
    local guid = Ask(UnitGUID, unit)
    local okName, name = false, nil
    if UnitName then
        okName, name = pcall(UnitName, unit)
    end
    name = okName and name or nil
    local plainName = name ~= nil and not Secret(name) and type(name) == "string" and name ~= "" and name or nil
    if type(guid) == "string" and guid ~= "" then
        return "guid:" .. guid, name
    elseif plainName then
        return "name:" .. plainName, name
    elseif plate then
        appearances = appearances + 1
        return "plate:" .. appearances, name
    end
    return nil, name
end

-- The class's colour as r, g, b, or nil.
local function ClassColor(token)
    local color = token and type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS[token]
    if type(color) == "table" and color.r then
        return color.r, color.g, color.b
    end
end

-- "Rogue 58": the class and level as the game names them, what is known of
-- them; "??" for a level too far above to tell.
local function Detail(entry)
    local parts = {}
    if entry.class then
        parts[#parts + 1] = entry.class
    end
    if entry.level then
        parts[#parts + 1] = entry.level == -1 and "??" or tostring(entry.level)
    end
    return table.concat(parts, " ")
end

local function Ago(seconds)
    seconds = math.max(0, math.floor(seconds))
    if seconds < 60 then
        return L["%d s"]:format(seconds)
    end
    return L["%d min"]:format(math.floor(seconds / 60))
end

-- Setting `name`, a whole number from `low` to `high`, its default when not one.
local function Count(name, low, high)
    local value = tonumber(settings and settings[name]) or module.defaults[name]
    return math.max(low, math.min(high, math.floor(value + 0.5)))
end

-- The sound chosen, a key of SOUNDS or "none"; an old switch's true or false
-- (or a key no longer there) is saved as its choice.
local function SoundChoice()
    local value = settings and settings.sound
    if value == false then
        value = "none"
    elseif value ~= "none" then
        local known = false
        for _, sound in ipairs(SOUNDS) do
            known = known or sound[1] == value
        end
        value = known and value or module.defaults.sound
    end
    if settings then
        settings.sound = value
    end
    return value
end

-- Plays sound `choice`, when the client has it.
local function Play(choice)
    for _, sound in ipairs(SOUNDS) do
        local kit = sound[1] == choice and type(SOUNDKIT) == "table" and SOUNDKIT[sound[2]]
        if kit and PlaySound then
            -- "Master", as RXPGuides plays it (Tips.lua:110). Not tested in game.
            pcall(PlaySound, kit, "Master")
        end
    end
end

-- Drawing ---------------------------------------------------------------------------

-- A surface as the flight bar's: the tooltip border in the classic theme,
-- flat in the dark.
local function Surface(frame)
    if Kit.Theme() == "classic" then
        Kit.Framed(frame, "tooltip", Kit.C_WINDOW)
    else
        Kit.Skin(frame, Kit.C_WINDOW, Kit.C_EDGE_STRONG)
    end
end

-- The big messages: a line each, "<name> — Rogue 58", in the kit's
-- text outlined to read on the game world, in frames of ours (no game
-- template; RareScanner builds its own warning frame too,
-- RareScanner.lua:582-590). The newest on top, the others below it, each
-- fading on its own; when they are as many as the setting allows, the oldest
-- goes. The name is a text of its own, the detail after it: a secret name
-- can be set but not joined to other text, nor measured. So the line is
-- centred by moving the name left by half the detail's width. GetStringWidth on a hidden frame's text, and the font's dash: not
-- tested in game.
-- Takes line `index` off `shown` (lines or samples), to use again.
local function Drop(index, shown)
    local line = table.remove(shown or lines, index)
    line:Hide()
    spare[#spare + 1] = line
end

local function Layout(shown)
    for index, line in ipairs(shown or lines) do
        line:ClearAllPoints()
        line:SetPoint("TOP", message, "TOP", 0, -(index - 1) * LINE_H)
    end
end

-- The big messages' size, 0.5 to 2.
local function MessageScale()
    return Count("messageScale", 50, 200) / 100
end

-- Puts the big messages where the player left them (MESSAGE_PLACE when the
-- saved place is not one), at their size. The place is kept in UIParent's
-- units: an anchor's offsets are in the frame's own, scaled, units, so they
-- are divided by the scale here and multiplied by it as a drag is saved.
-- Offsets in scaled units: not tested in game.
local function PlaceMessage()
    local at = settings and settings.messagePlace
    if not (type(at) == "table" and type(at[1]) == "string" and type(at[2]) == "string"
            and type(at[3]) == "number" and type(at[4]) == "number") then
        at = MESSAGE_PLACE
    end
    local scale = MessageScale()
    message:SetScale(scale)
    message:ClearAllPoints()
    message:SetPoint(at[1], UIParent, at[2], at[3] / scale, at[4] / scale)
end

-- The frame of the big messages: it takes the mouse only while placed,
-- dragged with the left button, its place saved as it is dropped (GetPoint
-- after a drag: not tested in game, as the list's).
local function BuildMessage()
    message = CreateFrame("Frame", nil, UIParent)
    message:SetSize(MESSAGE_W, MESSAGES * LINE_H)
    message:SetFrameStrata("HIGH")
    message:SetClampedToScreen(true)
    message:EnableMouse(false)
    message:SetMovable(true)
    message:RegisterForDrag("LeftButton")
    message:SetScript("OnDragStart", message.StartMoving)
    message:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint()
        if settings and point and relativePoint and x and y then
            local scale = MessageScale()
            settings.messagePlace = { point, relativePoint, x * scale, y * scale }
        end
    end)
    -- What can be dragged while placing: a faint fill behind the samples.
    message.area = message:CreateTexture(nil, "BACKGROUND")
    Kit.Color(message.area, Kit.C_WINDOW, 0.5)
    message.area:SetPoint("TOPLEFT")
    message.area:SetPoint("TOPRIGHT")
    message.area:Hide()
    message.lines, message.samples = lines, samples
    PlaceMessage()
    message:SetScript("OnUpdate", function(self)
        if placing then
            return
        end
        local now, gone = GetTime(), false
        for index = #lines, 1, -1 do
            local past = now - lines[index].at
            if past >= HOLD + FADE then
                Drop(index)
                gone = true
            elseif past > HOLD then
                lines[index]:SetAlpha(1 - (past - HOLD) / FADE)
            end
        end
        if gone then
            Layout()
        end
        if #lines == 0 then
            self:Hide()
        end
    end)
    message:Hide()
    module.message = message
end

-- A line of the big messages: a hidden one again, or a new one.
local function Line()
    local line = table.remove(spare)
    if line then
        return line
    end
    line = CreateFrame("Frame", nil, message)
    line:SetSize(MESSAGE_W, LINE_H)
    line.name = Kit.Text(line, "GameFontNormalLarge", Kit.C_TEXT, 24, true)
    line.detail = Kit.Text(line, "GameFontHighlight", Kit.C_TEXT, 18, true)
    line.detail:SetPoint("LEFT", line.name, "RIGHT", 6, 0)
    return line
end

-- Writes `entry` on `line`: its name, in its class's colour, then the rest.
local function Fill(line, entry)
    line.name:SetText(entry.name or "?")
    local r, g, b = ClassColor(entry.classToken)
    if r then
        line.name:SetTextColor(r, g, b)
    else
        line.name:SetTextColor(Kit.C_TEXT[1], Kit.C_TEXT[2], Kit.C_TEXT[3])
    end
    local detail = Detail(entry)
    line.detail:SetText(detail ~= "" and "— " .. detail or "")
    line.name:ClearAllPoints()
    line.name:SetPoint("CENTER", line, "CENTER", -(line.detail:GetStringWidth() or 0) / 2, 0)
    line:SetAlpha(1)
    line:Show()
end

-- While the big messages are placed, an alert's message is left out: the
-- samples stand in for it.
local function ShowMessage(entry)
    if placing then
        return
    end
    if not message then
        BuildMessage()
    end
    local most = Count("messages", 1, MESSAGES)
    while #lines >= most do
        Drop(#lines)
    end
    local line = Line()
    Fill(line, entry)
    line.at = GetTime()
    table.insert(lines, 1, line)
    Layout()
    message:Show()
end

-- Placing the big messages: samples, as many as "Messages at once", shown at
-- full strength where the messages appear, the frame taking the mouse to be
-- dragged; the messages shown before are dropped. Ends with `on` false, and
-- with the module off. Works with the big messages switched off too. The
-- frame keeps its size (a drag's saved anchor may be any of its points).
local function SetPlacing(on)
    local was = placing
    placing = active and on or false
    if not (placing or was) then
        return
    end
    if not message then
        BuildMessage()
    end
    for index = #samples, 1, -1 do
        Drop(index, samples)
    end
    message:EnableMouse(placing)
    message.area:SetShown(placing)
    if not placing then
        message:Hide()
        return
    end
    for index = #lines, 1, -1 do
        Drop(index)
    end
    local names = type(LOCALIZED_CLASS_NAMES_MALE) == "table" and LOCALIZED_CLASS_NAMES_MALE or {}
    for index = 1, Count("messages", 1, MESSAGES) do
        local sample = SAMPLES[index]
        local line = Line()
        Fill(line, { name = sample[1], classToken = sample[2], level = sample[3],
            class = names[sample[2]] or CLASS_NAMES[sample[2]] })
        samples[index] = line
    end
    Layout(samples)
    message.area:SetHeight(#samples * LINE_H)
    message:Show()
end

local Refresh -- (the list's, below)

local function PlaceList()
    local at = settings and settings.place
    if not (type(at) == "table" and type(at[1]) == "string" and type(at[2]) == "string"
            and type(at[3]) == "number" and type(at[4]) == "number") then
        at = LIST_PLACE
    end
    list:ClearAllPoints()
    list:SetPoint(at[1], UIParent, at[2], at[3], at[4])
end

-- Row `index` of the list, made the first time it is needed: the name in its
-- class's colour, class and level, how long ago.
local function ListRow(index)
    local row = list.rows[index]
    if row then
        return row
    end
    local y = -(LIST_TOP + (index - 1) * ROW_H)
    row = {}
    row.name = Kit.Text(list, "GameFontHighlightSmall", Kit.C_TEXT)
    row.name:SetPoint("TOPLEFT", 10, y)
    row.name:SetWidth(108)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.detail = Kit.Text(list, "GameFontHighlightSmall", Kit.C_MUTED)
    row.detail:SetPoint("TOPLEFT", 122, y)
    row.detail:SetWidth(84)
    row.detail:SetJustifyH("LEFT")
    row.detail:SetWordWrap(false)
    row.ago = Kit.Text(list, "GameFontHighlightSmall", Kit.C_MUTED)
    row.ago:SetPoint("TOPRIGHT", -10, y)
    row.ago:SetWidth(44)
    row.ago:SetJustifyH("RIGHT")
    list.rows[index] = row
    return row
end

-- The list: a small frame of ours, dragged with the left button (its place
-- saved as the flight bar's; GetPoint after a drag not tested in game),
-- closed with the kit's close button, a row per enemy (ListRow).
local function BuildList()
    list = CreateFrame("Frame", nil, UIParent)
    list:SetSize(LIST_W, LIST_TOP + ROW_H + 10)
    list:SetFrameStrata("MEDIUM")
    list:SetClampedToScreen(true)
    list:EnableMouse(true)
    list:SetMovable(true)
    list:RegisterForDrag("LeftButton")
    list:SetScript("OnDragStart", list.StartMoving)
    list:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint()
        if settings and point and relativePoint and x and y then
            settings.place = { point, relativePoint, x, y }
        end
    end)
    Surface(list)
    list.title = Kit.Text(list, "GameFontNormal", Kit.C_GOLD)
    list.title:SetPoint("TOPLEFT", 10, -12)
    list.title:SetText(L["Enemies seen"])
    list.close = Kit.CloseButton(list)
    list.close:ClearAllPoints()
    list.close:SetPoint("TOPRIGHT", -6, -6)
    list.rows = {}
    local wait = 0
    list:SetScript("OnUpdate", function(_, elapsed)
        wait = wait - (elapsed or 0)
        if wait <= 0 then
            wait = 1
            Refresh()
        end
    end)
    list:Hide()
    module.list = list
    PlaceList()
end

-- The enemies ------------------------------------------------------------------------

-- Forgets, for the repeat, the players unseen for the repeat time, and keeps
-- in `recent` only the entries still remembered or still listed.
local function Expire()
    local again, stay = Count("minutes", 1, 60) * 60, Count("listMinutes", 1, 60) * 60
    local now = GetTime()
    for index = #recent, 1, -1 do
        local entry = recent[index]
        if now - entry.at >= again and seen[entry.key] == entry then
            seen[entry.key] = nil
        end
        if seen[entry.key] ~= entry and now - entry.at >= stay then
            table.remove(recent, index)
        end
    end
end

-- The enemies to list: seen within the list's time, the latest seen first,
-- as many as the list holds.
local function Listed()
    local stay, now, listed = Count("listMinutes", 1, 60) * 60, GetTime(), {}
    for _, entry in ipairs(recent) do
        if now - entry.at < stay then
            listed[#listed + 1] = entry
        end
    end
    table.sort(listed, function(a, b)
        if a.at ~= b.at then
            return a.at > b.at
        end
        return a.order > b.order
    end)
    for index = #listed, Count("listMax", 1, LISTED) + 1, -1 do
        listed[index] = nil
    end
    return listed
end

-- Draws the list again; hides it with nobody left on it.
Refresh = function()
    if not list then
        return
    end
    Expire()
    local listed, now = Listed(), GetTime()
    for index = 1, math.max(#listed, #list.rows) do
        local entry = listed[index]
        local row = entry and ListRow(index) or list.rows[index]
        if entry then
            row.name:SetText(entry.name or "?")
            local r, g, b = ClassColor(entry.classToken)
            if r then
                row.name:SetTextColor(r, g, b)
            else
                row.name:SetTextColor(Kit.C_TEXT[1], Kit.C_TEXT[2], Kit.C_TEXT[3])
            end
            row.detail:SetText(Detail(entry))
            row.ago:SetText(Ago(now - entry.at))
        end
        row.name:SetShown(entry ~= nil)
        row.detail:SetShown(entry ~= nil)
        row.ago:SetShown(entry ~= nil)
    end
    -- As tall as its rows: it grows down from its top while placed by it.
    list:SetHeight(LIST_TOP + math.max(1, #listed) * ROW_H + 10)
    if #listed == 0 then
        list:Hide()
    end
end

local function Alert(entry)
    Play(SoundChoice())
    if settings.message then
        ShowMessage(entry)
    end
    if settings.list then
        if not list then
            BuildList()
        end
        list:Show()
        Refresh()
    end
end

-- Looks at `unit`: an enemy player not seen lately is alerted; one seen
-- lately is only seen again. `plate`: it came with its nameplate.
local function Look(unit, plate)
    if not active or not unit or Inside() then
        return
    end
    local enemy, level = Enemy(unit)
    if not enemy then
        return
    end
    local key, name = Identify(unit, plate)
    if not key then
        return
    end
    Expire()
    local entry = seen[key]
    if entry then
        entry.at = GetTime()
        return
    end
    local okClass, class, classToken = false, nil, nil
    if UnitClass then
        okClass, class, classToken = pcall(UnitClass, unit)
    end
    if not okClass or Secret(class) or Secret(classToken) then
        class, classToken = nil, nil
    end
    -- (one alerted before, forgotten for the repeat but still listed, leaves the list for the new one)
    for index = #recent, 1, -1 do
        if recent[index].key == key then
            table.remove(recent, index)
        end
    end
    alerts = alerts + 1
    entry = { key = key, name = name, class = class, classToken = classToken, level = level, at = GetTime(),
        order = alerts }
    seen[key] = entry
    table.insert(recent, 1, entry)
    Alert(entry)
end

local function OnEvent(_, event, unit)
    if event == "NAME_PLATE_UNIT_ADDED" then
        Look(unit, true)
    else
        Look(UNIT_OF[event], false)
    end
end

-- The module ------------------------------------------------------------------

function module.Enable(moduleSettings)
    settings, active = moduleSettings, true
    SoundChoice()
    if not listener then
        listener = CreateFrame("Frame")
        listener:SetScript("OnEvent", OnEvent)
    end
    for _, event in ipairs(EVENTS) do
        pcall(listener.RegisterEvent, listener, event)
    end
    if list then
        PlaceList()
    end
    if message then
        PlaceMessage()
    end
end

function module.Disable()
    active = false
    SetPlacing(false)
    if listener then
        for _, event in ipairs(EVENTS) do
            pcall(listener.UnregisterEvent, listener, event)
        end
    end
    seen, recent = {}, {}
    for index = #lines, 1, -1 do
        Drop(index)
    end
    if message then
        message:Hide()
    end
    if list then
        list:Hide()
    end
end

-- A switch row of setting `name`.
-- `after()`, when given, runs once the setting has changed.
local function Switch(label, help, name, after)
    return { label, help, function() return "", settings and settings[name] and true or false end,
        function()
            settings[name] = not settings[name]
            if after then
                after()
            end
        end }
end

-- The list shown or hidden as its switch turns: shown again with the enemies
-- still on it (none: it stays hidden until one is seen).
local function ListSwitched()
    if not settings.list then
        if list then
            list:Hide()
        end
    elseif active then
        if not list then
            BuildList()
        end
        list:Show()
        Refresh()
    end
end

-- A typed whole number of setting `name`, kept from `low` to `high`.
local function Number(label, help, name, low, high)
    return { label, help, boxes = { {
        function() return tostring(settings and settings[name] or 0) end,
        function(text)
            local value = tonumber(text)
            if value then
                settings[name] = math.max(low, math.min(high, math.floor(value + 0.5)))
            end
        end,
    } } }
end

-- The list of sounds to choose from, as Kit.SettingsCard's choices: those
-- the client has, then None.
local function SoundItems()
    local items, chosen = {}, SoundChoice()
    for _, sound in ipairs(SOUNDS) do
        if type(SOUNDKIT) == "table" and SOUNDKIT[sound[2]] then
            items[#items + 1] = { sound[1], sound[3], sound[1] == chosen }
        end
    end
    items[#items + 1] = { "none", L["None"], chosen == "none" }
    return items
end

local function SoundText()
    local chosen = SoundChoice()
    for _, sound in ipairs(SOUNDS) do
        if sound[1] == chosen then
            return sound[3]
        end
    end
    return L["None"]
end

function module.Rows(moduleSettings)
    settings = settings or moduleSettings
    return {
        { L["Enemy nameplates"], L["Enemy players are seen by their nameplates, up to about 40 yards away: turn on "
            .. "the game's enemy nameplates (and to see them out of combat, always show nameplates). Without them "
            .. "only your target, mouseover and focus are seen. This is the game's setting, not changed here."],
            function()
                local on = PlatesOn()
                if on == false then
                    return Kit.Hex(Kit.C_EMPTY) .. L["off in the game's settings"] .. "|r", false, true
                end
                return on and L["on"] or L["unknown"], on and true or false, true
            end,
            function() end },
        Switch(L["Only if attackable"], L["Alerts only for enemies you can attack now, flagged for PvP when the game "
            .. "says so."], "onlyAttackable"),
        Number(L["Ignore levels below"], L["Ignores enemies more than this many levels below you; 0 ignores none. An "
            .. "enemy whose level shows as a skull is never ignored."], "levelsBelow", 0, 60),
        Number(L["Same player again after, min"], L["A player already alerted is alerted again only once unseen "
            .. "for this many minutes, from 1 to 60. Each player has their own count, started over each time they "
            .. "are seen."], "minutes", 1, 60),
        { L["Sound"], L["The sound an alert plays; choosing one plays it. None: no sound."],
            choices = { SoundItems, function(value)
                settings.sound = value
                Play(value)
            end, SoundText } },
        Switch(L["Big message"], L["Shows a line in the middle of the screen with the enemy's name, class and "
            .. "level."], "message"),
        Number(L["Messages at once"], L["How many big messages show at once, from 1 to 5: the newest on top, each "
            .. "fading on its own; with all of them showing, a new one takes the oldest's place."], "messages", 1,
            MESSAGES),
        { L["Place the messages"], L["Shows sample messages where the big messages appear, to drag where you want "
            .. "them. Click again when they are in place."],
            function() return placing and L["Done"] or L["Move"], placing end,
            function() SetPlacing(not placing) end, action = true },
        { L["Size of the messages, %"], L["How big the big messages are drawn, from 50 to 200; they stay where you "
            .. "placed them."], slider = { 50, 200, 10, "%d%%", function() return Count("messageScale", 50, 200) end,
            function(value)
                settings.messageScale = math.max(50, math.min(200, math.floor(value + 0.5)))
                if message then
                    PlaceMessage()
                end
            end } },
        Switch(L["List of enemies"], L["Shows a small list of the enemies seen lately, the latest seen first; drag "
            .. "it to move it, close it with its X."], "list", ListSwitched),
        Number(L["Enemies listed, at most"], L["How many enemies the list shows at most, from 1 to 20."], "listMax",
            1, LISTED),
        Number(L["Listed for, min"], L["How long an enemy stays on the list once unseen, from 1 to 60 minutes."],
            "listMinutes", 1, 60),
    }
end

function module.WindowHidden()
    SetPlacing(false)
end

ns.AddModule(module)
