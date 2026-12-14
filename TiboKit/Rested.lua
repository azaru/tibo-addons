-- TiboKit rested XP: every character's on the account, recorded while each
-- plays, and /tibo rested, a window with a line per character on this realm
-- and faction.
-- License: GPL-3.0-or-later.
local Kit = TiboKit
local L = select(2, ...).L
local Text = Kit.Text

-- Account-wide, in TiboKitDB (the kit's SavedVariables; `scale` and
-- `windows` are Window.lua's, `check` Check.lua's, `theme` Theme.lua's):
--   characters["realm-faction"][name] = { class = "MAGE", rested = ...,
--     wellRested = its Well Rested rank, 0 to 5, as last read (nil: never) }
--   wellRested = the rank set by hand, 1 to 5, for the characters whose own
--     was never read (nil: none)
--   importedTiboCraftProfit = true once the import below has run
-- rested is { xp, bar (the level's XP), level, resting, at (time()) }, or
-- { max = true } at the top level. It's saved while you play (at logout the
-- game no longer says: no XP bar), so other characters' can be worked out.
-- Characters on another realm or faction are kept but not listed.
local db, myName

local function Characters()
    local key = (GetRealmName() or "") .. "-" .. (UnitFactionGroup("player") or "")
    db.characters[key] = db.characters[key] or {}
    return db.characters[key]
end

-- ONE-TIME IMPORT FROM TIBOCRAFTPROFIT ----------------------------------------
-- TiboCraftProfit kept rested XP before the kit did, in
-- TiboCraftProfitDB.characters (same buckets, same `class` and `rested`) and
-- TiboCraftProfitDB.wellRested. Copies, once, the characters the kit doesn't
-- know yet and the rank, so no alt's reading is lost. TiboCraftProfitDB is
-- only read. Delete this function and its call once every account has run it.
local function ImportFromTiboCraftProfit()
    local profit = type(TiboCraftProfitDB) == "table" and TiboCraftProfitDB or nil
    if db.importedTiboCraftProfit or not (profit and type(profit.characters) == "table") then
        return
    end
    for key, roster in pairs(profit.characters) do
        if type(key) == "string" and type(roster) == "table" then
            local mine = db.characters[key] or {}
            for name, entry in pairs(roster) do
                if type(name) == "string" and type(entry) == "table" and not mine[name] then
                    local r, copy = entry.rested, nil
                    if type(r) == "table" then
                        copy = { xp = r.xp, bar = r.bar, level = r.level, resting = r.resting, at = r.at, max = r.max }
                    end
                    mine[name] = { class = type(entry.class) == "string" and entry.class or nil, rested = copy }
                end
            end
            if next(mine) then
                db.characters[key] = mine
            end
        end
    end
    local rank = profit.wellRested
    if db.wellRested == nil and type(rank) == "number" and rank >= 1 and rank <= 5 and rank % 1 == 0 then
        db.wellRested = rank
    end
    db.importedTiboCraftProfit = true
end
-- END OF THE IMPORT FROM TIBOCRAFTPROFIT --------------------------------------

-- It caps at a level and a half and grows 5% of a level per 8 hours resting
-- (an inn or a city), a quarter of that elsewhere. The Legacy perk Well
-- Rested adds 4% to both per rank (up to 5). Legacy points are spent per
-- character, and only the played character's rank can be read.
local RESTED_CAP, RESTED_PER_HOUR, WELL_RESTED, WELL_RESTED_RANKS = 1.5, 0.05 / 8, 0.04, 5

-- The played character's Well Rested rank, 0 to 5, from its Legacy tree;
-- nil when the game doesn't answer (the traits may not be loaded at login)
-- or the node isn't a 5-rank one. The tree is in Blizzard's UI source for
-- 1.60.1 (LegacyConstantsDocumentation.lua), the node from the addon ShyXP
-- (Data/Rest.lua). Not tested in game; to confirm:
-- /dump C_Traits.GetNodeInfo(C_Traits.GetConfigIDByTreeID(1188), 110301)
local LEGACY_TREE_ADVENTURE, WELL_RESTED_NODE = 1188, 110301
local function ReadWellRested()
    local traits = C_Traits
    if not (type(traits) == "table" and traits.GetConfigIDByTreeID and traits.GetNodeInfo) then
        return nil
    end
    local ok, rank = pcall(function()
        local consts = type(Constants) == "table" and Constants.LegacyConsts
        local tree = type(consts) == "table" and consts.LEGACY_TREE_ADVENTURE_ID or LEGACY_TREE_ADVENTURE
        local configID = traits.GetConfigIDByTreeID(tree)
        local info = configID and traits.GetNodeInfo(configID, WELL_RESTED_NODE)
        if type(info) ~= "table" then
            return nil
        end
        local value, ranks = info.activeRank, info.maxRanks
        if type(issecretvalue) == "function" and (issecretvalue(value) or issecretvalue(ranks)) then
            return nil
        end
        if ranks == WELL_RESTED_RANKS and type(value) == "number" and value >= 0 and value <= WELL_RESTED_RANKS
            and value % 1 == 0 then
            return value
        end
    end)
    return ok and rank or nil
end

local function ScanRested()
    local me = db and myName and Characters()[myName]
    if not (me and GetXPExhaustion and UnitXPMax and IsResting) then
        return
    end
    if UnitClass then
        me.class = select(2, UnitClass("player")) or me.class -- for its color in the list
    end
    me.wellRested = ReadWellRested() or me.wellRested -- (0 is a reading: Lua's 0 is true)
    local bar = UnitXPMax("player")
    if not bar or bar <= 0 then
        return -- not loaded yet, or logging out: keep the last reading
    end
    if GetMaxPlayerLevel and UnitLevel("player") >= GetMaxPlayerLevel() then
        me.rested = { max = true }
        return
    end
    me.rested = { xp = GetXPExhaustion() or 0, bar = bar, level = UnitLevel("player"),
        resting = IsResting() and true or false, at = time() }
end

-- Sets the Well Rested rank (0 to 5) of the characters whose own was never
-- read; false when it isn't one, or before login.
function Kit.SetWellRested(rank)
    if not (db and rank and rank >= 0 and rank <= WELL_RESTED_RANKS and rank % 1 == 0) then
        return false
    end
    db.wellRested = rank > 0 and rank or nil
    return true
end

-- A line per character on this realm and faction, in color: its name in its
-- class color, a bar of how full its rested XP is now (others' worked out
-- since they logged out), and the days until it's full. Empty before login.
local GREY, GREEN, YELLOW, ORANGE, WHITE = "ffa0a0a0", "ff40c040", "ffffd100", "ffff8040", "ffffffff"
local function Paint(color, text) return "|c" .. color .. text .. "|r" end
local function Bar(share) -- ten marks, the full ones green
    local full = math.floor(share * 10 + 0.5)
    return Paint(GREY, "[") .. Paint(GREEN, string.rep("||", full)) .. Paint(GREY, string.rep("||", 10 - full) .. "]")
end
function Kit.RestedLines()
    if not (db and myName) then
        return {}
    end
    ScanRested()
    local names, lines, guessed = {}, {}, false -- (guessed: a line used the rank set by hand)
    local characters = Characters()
    for name in pairs(characters) do
        names[#names + 1] = name
    end
    table.sort(names)
    for _, name in ipairs(names) do
        local entry, line = characters[name], nil
        local r, well = entry.rested, entry.wellRested or db.wellRested or 0
        if not r or not r.max and not (r.bar and r.bar > 0) then
            line = Paint(GREY, L["no data yet: log in on it once"])
        elseif r.max then
            line = Paint(GREY, L["top level, no rested XP"])
        else
            guessed = guessed or entry.wellRested == nil
            local bonus = 1 + well * WELL_RESTED
            local cap, rate = r.bar * RESTED_CAP * bonus, r.bar * RESTED_PER_HOUR * bonus
            local xp = math.min(cap, r.xp + (time() - r.at) / 3600 * rate * (r.resting and 1 or 0.25))
            local days, share = (cap - xp) / rate / 24, xp / cap
            local where = name == myName and (r.resting and L["resting"] or L["not resting"])
                or (r.resting and L["logged out resting"] or L["logged out away from an inn"])
            line = string.format("%s %s %s %s ", Paint(GREY, L["level %d"]:format(r.level)), Bar(share),
                Paint(share >= 1 and GREEN or share >= 0.5 and YELLOW or WHITE, string.format("%.0f%%", share * 100)),
                Paint(GREY, L["(%.1f levels, %d / %d)"]:format(xp / r.bar, math.floor(xp), math.floor(cap))))
            if (entry.wellRested or 0) > 0 then
                line = line .. Paint(GREY, L["Well Rested %d"]:format(entry.wellRested)) .. " "
            end
            if xp >= cap then
                line = line .. Paint(GREEN, L["full"])
            elseif r.resting then
                line = line .. L["full in %s %s"]:format(Paint(WHITE, L["%.1f days"]:format(days)), Paint(GREEN, where))
            else
                line = line .. L["full in %s %s"]:format(Paint(WHITE, L["%.1f days"]:format(days * 4)),
                    Paint(ORANGE, where)) .. Paint(GREY, L[" (%.1f in an inn)"]:format(days))
            end
        end
        local color = entry.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[entry.class]
        lines[#lines + 1] = (color and color.colorStr and Paint(color.colorStr, name) or name) .. ": " .. line
    end
    if guessed and (db.wellRested or 0) > 0 then
        table.insert(lines, 1, Paint(GREY,
            L["Well Rested rank %d for characters not read yet (set with /tibo rested <0-5>)"]:format(db.wellRested)))
    end
    return lines
end

-- The window -----------------------------------------------------------------

-- (1020: room for the longest line, in Spanish: a 12-letter name away from
-- an inn with 6-digit XP and Well Rested 5; a longer one is cut with "...")
local WIDTH, HEADER, ROW, MAX_ROWS = 1020, Kit.HEADER, 18, 14
local PAD = 34 -- above and below the list, with 2px to spare so no scroll bar shows when every line fits
local frame

local function CreateWindow()
    frame = Kit.Shell("TiboKitRestedFrame", { width = WIDTH, height = HEADER + PAD + ROW, title = L["Rested XP"],
        icon = "Interface\\Icons\\Spell_Nature_Sleep" })
    frame.list = Kit.Scroll(frame, ROW * 3)
    frame.list:SetPoint("TOPLEFT", 20, -(HEADER + 16))
    frame.list:SetPoint("BOTTOMRIGHT", -30, 16)
    frame.list.content:SetWidth(WIDTH - 50)
    frame.lines = {}
end

-- Opens the window (or refreshes it when open) with Kit.RestedLines().
function Kit.ShowRested()
    if not frame then
        CreateWindow()
    end
    local lines = Kit.RestedLines()
    for index, text in ipairs(lines) do
        local line = frame.lines[index]
        if not line then
            line = Text(frame.list.content)
            line:SetPoint("TOPLEFT", 0, -(index - 1) * ROW)
            line:SetWidth(WIDTH - 50)
            line:SetJustifyH("LEFT")
            line:SetWordWrap(false)
            frame.lines[index] = line
        end
        line:SetText(text)
        line:Show()
    end
    for index = #lines + 1, #frame.lines do
        frame.lines[index]:Hide()
    end
    frame:SetHeight(HEADER + PAD + math.max(1, math.min(MAX_ROWS, #lines)) * ROW)
    frame.list:Fit(#lines * ROW)
    frame:Show()
end

Kit.AddCommand("rested", "[0-5]",
    L["every character's rested XP and when it's full; a number sets the Well Rested rank (Legacy) of characters"
        .. " not read yet"],
    function(rest)
        if rest ~= "" and not Kit.SetWellRested(tonumber(rest)) then
            print(L["TiboKit: /tibo rested <0-5> sets the Well Rested rank (Legacy) of characters not read yet;"
                .. " each one's own is read at login"])
            return
        end
        Kit.ShowRested()
    end)

-- Recording ------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_LOGOUT")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_UPDATE_RESTING", "UPDATE_EXHAUSTION", "PLAYER_XP_UPDATE",
    "PLAYER_LEVEL_UP", "TRAIT_CONFIG_UPDATED", "TRAIT_NODE_CHANGED" }) do
    pcall(events.RegisterEvent, events, event) -- not every client has every event
end
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        -- Every addon's SavedVariables are loaded by now.
        TiboKitDB = type(TiboKitDB) == "table" and TiboKitDB or {}
        db = TiboKitDB
        db.characters = db.characters or {}
        ImportFromTiboCraftProfit() -- first: it only adds characters the kit doesn't know
        myName = GetUnitName and GetUnitName("player") or UnitName("player")
        local characters = Characters()
        characters[myName] = characters[myName] or {}
        ScanRested()
    elseif event == "PLAYER_LOGOUT" or event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_UPDATE_RESTING"
        or event == "UPDATE_EXHAUSTION" or event == "PLAYER_XP_UPDATE" or event == "PLAYER_LEVEL_UP"
        or event == "TRAIT_CONFIG_UPDATED" or event == "TRAIT_NODE_CHANGED" then
        ScanRested()
    end
end)
