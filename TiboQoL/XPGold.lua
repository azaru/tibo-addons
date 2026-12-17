-- The XP and gold module: a small window with the XP and the gold gained
-- this session, each with its pace an hour (the session's average), and the
-- time to the next level at that pace. A session starts at login; a reload
-- keeps it (PLAYER_ENTERING_WORLD's isInitialLogin), and Reset starts it
-- over. The gold is only the money looted: a rise of the player's money
-- counts while a loot window is open (LOOT_OPENED to LOOT_CLOSED), or for
-- GRACE seconds after it closes, after a LOOT_READY or after a
-- CHAT_MSG_MONEY (the game's "You loot" line, and a group's share, which
-- opens no window); any other rise (mail, auctions, trades, quests, a
-- vendor) does not. LOOT_READY only opens the GRACE seconds: it may come
-- more than once (FastLoot.lua), and a window held open by it alone could
-- stay open. The event's text is never read: on this client a chat line's
-- text may be a secret value (QuestieTrace checks issecretvalue on it,
-- Core.SanitizeChatMsgArgs, for CHAT_MSG_MONEY among others,
-- QuestieTrace.lua:264).
--
-- Settings, in TiboQoLDB.modules.xpGold (Core.lua):
--   enabled = whether the module is on (default true)
--   xp, gold, level = whether the window shows the XP line, the gold line
--     and the time to the next level (default all true; XP and the time
--     are hidden at the top level whatever they say)
--   scale = the window's size in percent, 50 to 200 (default 100)
--   place = { point, relativePoint, x, y }: where the player dragged the
--     window, anchored to UIParent, x and y in UIParent's units whatever the
--     window's scale (nil: DEFAULT_PLACE)
-- Per character, in TiboQoLCharDB:
--   xpGold = { start, xp, gold }: the session, kept for a reload; start its
--     time(), xp the XP gained, gold the copper looted. Cleared with the
--     module off.
-- License: GPL-3.0-or-later.
local _, ns = ...
local Kit, L = TiboKit, ns.L

local WIDTH, TOP, ROW_H = 250, 36, 16
local DEFAULT_PLACE = { "TOPLEFT", "TOPLEFT", 20, -220 }
local GRACE = 2 -- seconds a money rise still counts as loot after the loot window or a "You loot" line
local STEADY = 60 -- seconds of session before a pace an hour is shown
-- Events, as registered on this client: PLAYER_XP_UPDATE by TiboKit
-- (Rested.lua); PLAYER_MONEY by Auctionator
-- (Source_LegacyAH/Tabs/Buying/Mixins/CurrentPrices.lua:2); CHAT_MSG_MONEY
-- by Questie (Modules/EventHandler/EventHandler.lua:296); LOOT_OPENED by
-- ForeverDungeonJournal (Systems/RPGMode.lua:1337); LOOT_READY and
-- LOOT_CLOSED by Faster Loot. Their order around a looted coin is not
-- tested in game: hence GRACE, and a rise kept for a "You loot" line coming
-- after it.
local EVENTS = { "PLAYER_ENTERING_WORLD", "PLAYER_XP_UPDATE", "PLAYER_MONEY", "CHAT_MSG_MONEY", "LOOT_OPENED",
    "LOOT_READY", "LOOT_CLOSED" }
local GOLD = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
local SILVER = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
local COPPER = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"

local module = { key = "xpGold", defaults = { enabled = true, xp = true, gold = true, level = true, scale = 100 } }
module.title = L["XP and gold"]
module.summary = L["Per hour and this session"]
module.description = L["A small window with the XP and the gold gained this session, how much an hour, and the "
    .. "time to the next level. A session starts when you log in (a reload keeps it); Reset starts it over. Gold "
    .. "counts only money looted, your share in a group too: not mail, auctions, trades, quests or sales. Drag "
    .. "the window to move it."]

local settings, active
local session -- TiboQoLCharDB.xpGold (see above)
-- What was last read, to count the next change from: { xp, max, level }
-- and the copper held; nil while unknown.
local lastXP, lastMoney
local looting = false -- a loot window is open
local lootUntil = 0 -- GetTime() until which a money rise still counts as loot
local pending -- a money rise not known to be loot yet: { copper, at = GetTime() }
local window, events

-- The game ----------------------------------------------------------------------

-- `fn(...)`'s first answer when it is a plain number, else nil.
local function Number(fn, ...)
    if not fn then
        return nil
    end
    local ok, value = pcall(fn, ...)
    if not ok or (type(issecretvalue) == "function" and issecretvalue(value)) then
        return nil
    end
    return type(value) == "number" and value or nil
end

-- The player's XP as { xp, max, level }, or nil before the game has it
-- (UnitXPMax 0, as TiboKit's Rested.lua reads it). UnitXP and UnitXPMax:
-- RXPGuides functions.lua:3411 and Communications.lua:245, unguarded.
local function ReadXP()
    local xp, max, level = Number(UnitXP, "player"), Number(UnitXPMax, "player"), Number(UnitLevel, "player")
    if not (xp and max and level) or max <= 0 then
        return nil
    end
    return { xp = xp, max = max, level = level }
end

-- Whether the player is at the top level, where XP no longer counts.
local function TopLevel()
    local level, top = Number(UnitLevel, "player"), Number(GetMaxPlayerLevel)
    return level ~= nil and top ~= nil and level >= top
end

-- GetMoney: Auctionator (Source_LegacyAH/Tabs/Buying/Mixins/BuyDialog.lua:203).
local function ReadMoney()
    return Number(GetMoney)
end

-- The session ------------------------------------------------------------------

local function Baseline()
    lastXP, lastMoney = ReadXP(), ReadMoney()
end

local function NewSession()
    session = { start = time(), xp = 0, gold = 0 }
    ns.Character().xpGold = session
    pending, lootUntil = nil, 0
    Baseline()
end

-- The session saved before a reload, when it is one; else a new one.
local function Resume()
    local saved = ns.Character().xpGold
    if type(saved) == "table" and type(saved.start) == "number" and type(saved.xp) == "number"
            and type(saved.gold) == "number" then
        session = saved
        Baseline()
    else
        NewSession()
    end
end

-- Counts the XP gained since last read. A level gained shows as the XP
-- falling, or the level rising (UnitLevel may answer the new level only
-- later): the rest of the old level, then the new XP. The level counted is
-- kept, so the same level is not counted twice once UnitLevel catches up.
local function CountXP()
    local now = ReadXP()
    if not now then
        return
    end
    if lastXP then
        if now.level > lastXP.level or now.xp < lastXP.xp then
            session.xp = session.xp + (lastXP.max - lastXP.xp) + now.xp
            now.level = math.max(now.level, lastXP.level + 1)
        else
            session.xp = session.xp + now.xp - lastXP.xp
        end
    end
    lastXP = now
end

local function Looting()
    return looting or GetTime() <= lootUntil
end

-- Counts a money rise as loot, or keeps it for a "You loot" line to come.
-- Every change moves the baseline, so a rise not counted never is later.
local function CountMoney()
    local now = ReadMoney()
    if not now then
        return
    end
    if lastMoney and now > lastMoney then
        if Looting() then
            session.gold = session.gold + now - lastMoney
        else
            pending = { now - lastMoney, at = GetTime() }
        end
    end
    lastMoney = now
end

local function MoneyLooted()
    lootUntil = GetTime() + GRACE
    if pending and GetTime() - pending.at <= GRACE then
        session.gold = session.gold + pending[1]
    end
    pending = nil
end

-- Texts --------------------------------------------------------------------------

-- "3[gold] 20[silver]": the two largest coins, with the game's icons.
local function Money(copper)
    copper = math.max(0, math.floor(copper + 0.5))
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if g > 0 then
        return ("%d%s %d%s"):format(g, GOLD, s, SILVER)
    elseif s > 0 then
        return ("%d%s %d%s"):format(s, SILVER, c, COPPER)
    end
    return ("%d%s"):format(c, COPPER)
end

-- 12345 as "12.3k".
local function Short(amount)
    if amount >= 1000000 then
        return ("%.1fM"):format(amount / 1000000)
    elseif amount >= 10000 then
        return ("%.1fk"):format(amount / 1000)
    end
    return tostring(math.floor(amount + 0.5))
end

local function Clock(seconds)
    seconds = math.max(0, math.floor(seconds))
    return ("%d:%02d:%02d"):format(math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60)
end

local function Duration(seconds)
    local minutes = math.max(1, math.floor(seconds / 60 + 0.5))
    if minutes >= 60 then
        return L["%d h %d min"]:format(math.floor(minutes / 60), minutes % 60)
    end
    return L["%d min"]:format(minutes)
end

-- Seconds since the session started.
local function Elapsed()
    return session and math.max(0, time() - session.start) or 0
end

-- `amount` an hour over the session, nil before STEADY seconds.
local function PerHour(amount)
    local elapsed = Elapsed()
    return elapsed >= STEADY and amount * 3600 / elapsed or nil
end

-- The window ---------------------------------------------------------------------

local function Scale()
    local value = tonumber(settings and settings.scale) or 100
    return math.max(50, math.min(200, math.floor(value + 0.5))) / 100
end

-- Puts the window where the player left it, at its size; its place kept in
-- UIParent's units as the PvP alert's big messages are (PvPAlert.lua's
-- PlaceMessage). Offsets in scaled units: not tested in game.
local function Place()
    local at = settings and settings.place
    if not (type(at) == "table" and type(at[1]) == "string" and type(at[2]) == "string"
            and type(at[3]) == "number" and type(at[4]) == "number") then
        at = DEFAULT_PLACE
    end
    local scale = Scale()
    window:SetScale(scale)
    window:ClearAllPoints()
    window:SetPoint(at[1], UIParent, at[2], at[3] / scale, at[4] / scale)
end

-- A line of the window: its name, the session's total and the pace an hour.
local function Line()
    local line = {}
    line.name = Kit.Text(window, "GameFontHighlightSmall", Kit.C_MUTED)
    line.name:SetWidth(52)
    line.name:SetJustifyH("LEFT")
    line.name:SetWordWrap(false)
    line.total = Kit.Text(window, "GameFontHighlightSmall", Kit.C_TEXT)
    line.total:SetWidth(86)
    line.total:SetJustifyH("RIGHT")
    line.rate = Kit.Text(window, "GameFontHighlightSmall", Kit.C_TEXT)
    line.rate:SetWidth(92)
    line.rate:SetJustifyH("RIGHT")
    return line
end

-- Puts `line` at row `index` (nil: hidden).
local function Put(line, index)
    for _, text in ipairs({ line.name, line.total, line.rate }) do
        text:SetShown(index ~= nil)
    end
    if index then
        local y = -(TOP + (index - 1) * ROW_H)
        line.name:ClearAllPoints()
        line.name:SetPoint("TOPLEFT", 10, y)
        line.total:ClearAllPoints()
        line.total:SetPoint("TOPLEFT", 62, y)
        line.rate:ClearAllPoints()
        line.rate:SetPoint("TOPRIGHT", -10, y)
    end
end

-- Writes the session on the window, its lines as the settings say.
local function Refresh()
    if not (window and session) then
        return
    end
    window.clock:SetText(Clock(Elapsed()))
    local top = TopLevel()
    local shown = 0
    local function Next()
        shown = shown + 1
        return shown
    end

    local xp = window.xp
    if settings.xp and not top then
        local rate = PerHour(session.xp)
        xp.total:SetText(Short(session.xp))
        xp.rate:SetText(rate and L["%s /h"]:format(Short(rate)) or "-")
        Put(xp, Next())
    else
        Put(xp, nil)
    end

    local gold = window.gold
    if settings.gold then
        local rate = PerHour(session.gold)
        gold.total:SetText(Money(session.gold))
        gold.rate:SetText(rate and L["%s /h"]:format(Money(rate)) or "-")
        Put(gold, Next())
    else
        Put(gold, nil)
    end

    local level = window.level
    if settings.level and not top then
        local now, rate = ReadXP(), PerHour(session.xp)
        level.total:SetText("")
        level.rate:SetText(now and rate and rate > 0 and Duration((now.max - now.xp) / rate * 3600) or "-")
        Put(level, Next())
    else
        Put(level, nil)
    end

    window:SetHeight(TOP + shown * ROW_H + (shown > 0 and 8 or 0))
end

-- The window: a small frame of ours as the PvP alert's list, dragged with
-- the left button (GetPoint after a drag: not tested in game), the session's
-- time after its title and Reset at its top right; drawn again every second.
local function Build()
    window = CreateFrame("Frame", nil, UIParent)
    window:SetSize(WIDTH, TOP + 3 * ROW_H + 8)
    window:SetFrameStrata("MEDIUM")
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    window:SetMovable(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint()
        if settings and point and relativePoint and x and y then
            local scale = Scale()
            settings.place = { point, relativePoint, x * scale, y * scale }
        end
    end)
    if Kit.Theme() == "classic" then
        Kit.Framed(window, "tooltip", Kit.C_WINDOW)
    else
        Kit.Skin(window, Kit.C_WINDOW, Kit.C_EDGE_STRONG)
    end
    window.title = Kit.Text(window, "GameFontNormal", Kit.C_GOLD)
    window.title:SetPoint("TOPLEFT", 10, -12)
    window.title:SetText(L["Session"])
    window.clock = Kit.Text(window, "GameFontHighlightSmall", Kit.C_MUTED)
    window.clock:SetPoint("LEFT", window.title, "RIGHT", 8, 0)
    window.reset = Kit.FlatButton(window, 50, L["Reset"], function()
        NewSession()
        Refresh()
    end)
    Kit.SetLabel(window.reset, L["Reset"], 50)
    window.reset:SetHeight(20)
    window.reset:SetPoint("TOPRIGHT", -6, -6)
    window.reset.tipTitle = L["Reset"]
    window.reset.tipText = L["Starts the session over: XP, gold and time from zero."]
    window.xp, window.gold, window.level = Line(), Line(), Line()
    window.xp.name:SetText(L["XP"])
    window.gold.name:SetText(L["Gold"])
    window.level.name:SetText(L["Next level in"])
    window.level.name:SetWidth(WIDTH - 20 - 92) -- (this line has no total)
    local wait = 0
    window:SetScript("OnUpdate", function(_, elapsed)
        wait = wait - (elapsed or 0)
        if wait <= 0 then
            wait = 1
            Refresh()
        end
    end)
    window:Hide()
    module.window = window
end

-- Events -------------------------------------------------------------------------

local function OnEvent(_, event, isInitialLogin)
    if not session then
        return
    end
    if event == "PLAYER_ENTERING_WORLD" then
        -- isInitialLogin: true at login, false at a reload or a loading
        -- screen, as SkillUp Forever's ForeverCore reads it on this client
        -- (Libs/ForeverCore/Core/Capture.lua:222). Not tested in game.
        if isInitialLogin then
            NewSession()
        else
            Baseline()
        end
    elseif event == "PLAYER_XP_UPDATE" then
        CountXP()
    elseif event == "PLAYER_MONEY" then
        CountMoney()
    elseif event == "CHAT_MSG_MONEY" then
        MoneyLooted()
    elseif event == "LOOT_CLOSED" then
        looting, lootUntil = false, GetTime() + GRACE
    elseif event == "LOOT_OPENED" then
        looting = true
    else
        lootUntil = GetTime() + GRACE
    end
    Refresh()
end

-- The module ------------------------------------------------------------------

function module.Enable(moduleSettings)
    settings, active = moduleSettings, true
    if not window then
        Build()
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
    end
    for _, event in ipairs(EVENTS) do
        pcall(events.RegisterEvent, events, event)
    end
    looting = false
    Resume()
    Place()
    window:Show()
    Refresh()
end

function module.Disable()
    active, session, pending, lastXP, lastMoney, looting = false, nil, nil, nil, nil, false
    if TiboQoLCharDB then
        ns.Character().xpGold = nil
    end
    if events then
        for _, event in ipairs(EVENTS) do
            pcall(events.UnregisterEvent, events, event)
        end
    end
    if window then
        window:Hide()
    end
end

-- A switch row of setting `name`; the window drawn again as it turns.
local function Switch(label, help, name)
    return { label, help, function() return "", settings and settings[name] and true or false end,
        function()
            settings[name] = not settings[name]
            Refresh()
        end }
end

function module.Rows(moduleSettings)
    settings = settings or moduleSettings
    return {
        Switch(L["XP"], L["The XP gained this session, and how much an hour. Hidden at the top level."], "xp"),
        Switch(L["Gold"], L["The money looted this session, and how much an hour: from corpses and chests, your "
            .. "share in a group too. Not mail, auctions, trades, quests or sales to a vendor."], "gold"),
        Switch(L["Next level in"], L["How long to the next level at this session's pace. Hidden at the top "
            .. "level."], "level"),
        { L["Size of the window, %"], L["How big the window is drawn, from 50 to 200; it stays where you placed "
            .. "it."], slider = { 50, 200, 10, "%d%%", function() return Scale() * 100 end,
            function(value)
                settings.scale = math.max(50, math.min(200, math.floor(value + 0.5)))
                if window then
                    Place()
                end
            end } },
        { L["Reset the session"], L["Starts the session over: XP, gold and time from zero. A session also starts "
            .. "each time you log in; a reload keeps it."],
            function() return L["Reset"] end,
            function()
                if active then
                    NewSession()
                    Refresh()
                end
            end, action = true },
    }
end

ns.AddModule(module)
