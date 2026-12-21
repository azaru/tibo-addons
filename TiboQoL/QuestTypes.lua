-- The quest types module: a window of its own (/tibo qol quests, or the row
-- on its page) listing the quests in the character's quest log, each in one
-- group, the first whose rule it meets, in this order:
--   1 Keep for later: marked by the player (the check on every row). No
--     Abandon on its rows nor for the group: unmark a quest first.
--   2 Dungeon and raid: Dungeons.QuestIndex's `dungeon` or `raid` has it
--     (the row names the dungeon), or the game's tag for it is dungeon (81)
--     or raid (62).
--   3 Leads to a dungeon: QuestIndex's `leadsTo` or `hidden` has it (the row
--     names the dungeon's quest and the dungeon, "optional" when every lead
--     is optional).
--   4 Class: Quests.Sort's kind "class", Quests.Get's `classes` not 0, or
--     the game's tag class (21).
--   5 Profession: Sort's kind "profession", or Get's `skill`.
--   6 Chain: Quests.Followups has a quest after it (the row names the
--     next), or Get has a preQuestGroup or preQuestSingle.
--   7 Open world: the rest.
-- Each row: the quest's level and name, and tags where true: elite (game
-- tag 1), PvP (41), event (Sort's kind "event"), complete (ready to hand in,
-- the log's own flag), and "upgrade reward" when one of the rewards the game
-- gives for the log quest (GetQuestLogChoiceInfo and GetQuestLogRewardInfo
-- by quest ID, as Forever Leveling BiS reads them: QuestWindow.lua's
-- RewardIds) gains the main spec anything (TiboHub.Scores.Gain on line 1
-- above 0; that addon's own arrow waits for 5%, a threshold the hub does
-- not give), and "gear planned for" when a gear plan has a character wear
-- one of its rewards (TiboHub.GearPlan.Quest, when the hub has it and a
-- provider: the row's tooltip says who, which item and from which level).
-- A tag never moves a quest. Tag IDs as Questie gives them on this client
-- (Database/QuestieDB.lua's questTagIds).
-- The log is read as Questie and RXPGuides read it on this client:
-- C_QuestLog.GetNumQuestLogEntries and GetInfo (questID, isHeader, title,
-- level), else GetNumQuestLogEntries and GetQuestLogTitle (its 8th answer
-- the quest ID, its 6th 1 when complete); headers left out. Quests under a
-- collapsed header may not be listed. The quest data comes from TiboHub
-- (`Quests`, and `Dungeons` and `Scores` when there: an optional
-- dependency, looked up only while the window shows; Followups walks every
-- quest on its first call of a session). Without TiboHub, its quest data or
-- the game's quest log, the window shows one line saying what is missing
-- and nothing else; without dungeon data, groups 2 and 3 go by the game's
-- tag alone and a quiet line says dungeon chains are not known.
--
-- Abandoning is irreversible, so: a row's Abandon and a group's "Abandon
-- all" only open a confirmation (the game's dialog box) that names every
-- quest it will abandon, at most NAMED of them (the others left for another
-- click, and said so); "Abandon all" leaves out complete quests, and those
-- the game does not say are unfinished, and those whose reward is in a gear
-- plan, and names them as left out; a row's Abandon on a quest whose reward
-- is in a gear plan says so in its dialog, naming who. Abandoning happens
-- only in that dialog's accept, never from an event, a timer or OnUpdate; there, with the module on and the
-- window shown, for each quest named: still in the log, still in that
-- group, not kept, for "Abandon all" not complete nor in a gear plan, not
-- in combat (InCombatLockdown), and
-- C_QuestLog.CanAbandonQuest where the client has it; then the quest is
-- selected and the selection read back and compared, SetAbandonQuest marks
-- it, the target is read back and compared, and only then AbandonQuest; the
-- previous selection is put back after. One API family does all of it,
-- never one function from each: where C_QuestLog selects by quest ID
-- (SetSelectedQuest and GetSelectedQuest), C_QuestLog.SetAbandonQuest and
-- AbandonQuest when both exist, else the global pair; where
-- SelectQuestLogEntry selects by the quest's index read again, the global
-- pair. On this client ForeverDungeonJournal pairs select and set so
-- (Journal.lua's AbandonQuestByID, which leaves the abandon to the game's
-- dialog), and RXPGuides takes C_QuestLog first for select, set and abandon
-- (QuestLog.lua's orphans:AbandonQuest); Questie's compat selects through
-- C_QuestLog but sets and abandons through the globals first
-- (QuestieCompat.lua, used by TrackerMenu.lua), which this does only when
-- the C_QuestLog pair is missing. The target read back:
-- C_QuestLog.GetAbandonQuest equal to the quest ID where it exists (not
-- seen on this client: no addon installed here calls it), else
-- GetAbandonQuestName equal to the quest's title as the log gave it (as
-- Questie's TrackerMenu.lua and ForeverDungeonJournal read it after the
-- set; two quests of one title cannot be told apart by it, and a name the
-- client gives otherwise than the log, or empty, skips every quest). An answer that
-- cannot be read, or that names another quest, skips the quest. Where the
-- client has neither, it offers no read-back and the quest goes on its
-- selection's alone. Questie's last fallback for the name, the selected
-- quest's title, is not used: it reads the selection, not the target. RXP
-- spreads several abandons over frames; here they are all in the one click,
-- which is not tested in game. The status line says how many were abandoned
-- and, after the next quest log event, how many are still in the log. Not
-- tested in game: any of it.
-- The window's size is the kit's (Kit.Shell's `resize`): its base size until
-- the player drags its grip, then the size saved; the list, its cards and
-- their rows as wide as the window, the list as tall (Layout).
--
-- Settings, in TiboQoLDB.modules.questTypes (Core.lua):
--   enabled = whether the module is on (default true)
-- Per character, in TiboQoLCharDB:
--   questTypesKeep = { [questID] = true }: quests the player keeps for later
--     (nil: none)
-- License: GPL-3.0-or-later.
local _, ns = ...
local Kit, L = TiboKit, ns.L

local WIDTH, HEIGHT, PAD, GAP = 600, 580, 14, 10 -- its base size
-- The least size: a row's name and detail still a few words before Keep and
-- Abandon, and a card with a row or two; no limit but the screen past it.
local MIN_WIDTH, MIN_HEIGHT, MAX_SIZE = 440, 320, 4000
local BAR = 10 -- room for the scroll bar
local TOP = Kit.HEADER + 10
local ROW_H = 36
local NOTE_Y = 40 -- a group's note, under its card's rule
local NAMED = 12 -- the most quests one confirmation names
local TAG_ELITE, TAG_CLASS, TAG_PVP, TAG_RAID, TAG_DUNGEON = 1, 21, 41, 62, 81
local KEEP, DUNGEON, LEADS, CLASS, PROFESSION, CHAIN, WORLD = 1, 2, 3, 4, 5, 6, 7
local DIALOG = "TIBOQOL_ABANDON_QUESTS" -- (its key in StaticPopupDialogs)
-- Events, as QuestItems.lua registers them (Questie's on this client).
local EVENTS = { "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "QUEST_REMOVED" }

local module = { key = "questTypes", command = "quests", defaults = { enabled = true } }
module.title = L["Quest types"]
module.summary = L["Your quests by kind"]
module.description = L["A window sorting the quests in your log: kept for later, dungeon and raid, leading to a "
    .. "dungeon, class, profession, chain and open world, with elite, PvP, event, complete, upgrade reward and planned "
    .. "gear tags. "
    .. "Abandon a quest or a whole group, always after a confirmation naming each quest. Needs TiboHub and its quest "
    .. "data. Also /tibo qol quests."]

local active, window, events
local column = WIDTH - 2 * PAD - BAR -- the list's width, from the window's (Layout)
local drawn, drawnMissing -- whether Draw ran, and its `missing`: drawn again at another width
-- What the last refresh found: groups[1..7] = { entry, ... }, an entry
-- { id, title, logTitle, level, complete, index, group, detail, tags,
-- planned (Planned's, nil: none) }; byId[id] = entry.
local groups, byId = {}, {}
local dungeonsKnown, dungeonsName = true, nil -- (the name: the dungeon data's addon, for the quiet line)
-- The quests the last accept abandoned, until the next log event reports
-- how many are still in the log (nil: none).
local pending
local Refresh

-- The game ----------------------------------------------------------------------

-- pcall(fn, ...), false when fn is missing: callers tell a failure from an
-- answer of nil.
local function Call(fn, ...)
    if type(fn) ~= "function" then
        return false
    end
    return pcall(fn, ...)
end

-- The log's count and entry functions; the third true for the older one
-- (GetQuestLogTitle's answers instead of GetInfo's table). Nil when the
-- client has neither.
local function LogFunctions()
    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
        return C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo, false
    end
    if GetNumQuestLogEntries and GetQuestLogTitle then
        return GetNumQuestLogEntries, GetQuestLogTitle, true
    end
end

-- Whether quest `id`, at log index `index`, is ready to hand in, for
-- GetInfo's log: C_QuestLog.IsComplete, else GetQuestLogTitle's 6th answer
-- (as RXPGuides' IsQuestComplete reads them); nil when the game does not
-- say.
local function Complete(id, index)
    if C_QuestLog and C_QuestLog.IsComplete then
        local ok, done = Call(C_QuestLog.IsComplete, id)
        if ok then
            return done and true or false
        end
        return nil
    end
    local ok, _, _, _, _, _, done, _, questID = Call(GetQuestLogTitle, index)
    if ok and questID == id then
        return done == 1
    end
end

-- The quests in the log, in its order: { { id, title, logTitle (the title
-- as the log gave it, nil when not a string), level, complete (nil: not
-- known), index } }, headers left out; nil when it cannot be read.
local function ReadLog()
    local Count, Info, older = LogFunctions()
    if not Count then
        return nil
    end
    local ok, count = Call(Count)
    if not ok then
        return nil
    end
    local quests = {}
    for index = 1, tonumber(count) or 0 do
        local entry
        if older then
            local okInfo, title, level, _, isHeader, _, complete, _, id = Call(Info, index)
            if okInfo and not isHeader and type(id) == "number" and id > 0 then
                entry = { id = id, title = title, level = level, complete = complete == 1 }
            end
        else
            local okInfo, info = Call(Info, index)
            if okInfo and type(info) == "table" and not info.isHeader and type(info.questID) == "number"
                    and info.questID > 0 then
                entry = { id = info.questID, title = info.title, level = info.level,
                    complete = Complete(info.questID, index) }
            end
        end
        if entry then
            entry.index = index
            entry.logTitle = type(entry.title) == "string" and entry.title or nil
            entry.title = entry.logTitle or L["Quest %d"]:format(entry.id)
            entry.level = tonumber(entry.level)
            quests[#quests + 1] = entry
        end
    end
    return quests
end

-- The game's tag ID for quest `id`, nil when none or unknown:
-- C_QuestLog.GetQuestTagInfo's table, else GetQuestTagInfo's first answer.
local function Tag(id)
    if C_QuestLog and C_QuestLog.GetQuestTagInfo then
        local ok, info = Call(C_QuestLog.GetQuestTagInfo, id)
        return ok and type(info) == "table" and tonumber(info.tagID) or nil
    end
    local ok, tagID = Call(GetQuestTagInfo, id)
    return ok and tonumber(tagID) or nil
end

local function InCombat()
    local ok, combat = Call(InCombatLockdown)
    return ok and combat and true or false
end

-- The item ID among a reward info call's answers: the largest number from
-- the 6th to the 9th (Forever Leveling BiS's InfoItemId: the item ID is
-- the 6th, one place later while the name has not loaded).
local function InfoItemId(ok, ...)
    if not ok then
        return nil
    end
    local id
    for i = 6, math.min(select("#", ...), 9) do
        local value = select(i, ...)
        if type(value) == "number" and (not id or value > id) then
            id = value
        end
    end
    return id
end

-- The item IDs of log quest `id`'s rewards, choices and the rest.
local function RewardIds(id)
    local ids = {}
    local ok, count = Call(GetNumQuestLogChoices, id, true)
    for i = 1, ok and tonumber(count) or 0 do
        ids[#ids + 1] = InfoItemId(Call(GetQuestLogChoiceInfo, i, id))
    end
    ok, count = Call(GetNumQuestLogRewards, id)
    for i = 1, ok and tonumber(count) or 0 do
        ids[#ids + 1] = InfoItemId(Call(GetQuestLogRewardInfo, i, id))
    end
    return ids
end

local function Kept()
    local character = ns.Character()
    if type(character.questTypesKeep) ~= "table" then
        character.questTypesKeep = {}
    end
    return character.questTypesKeep
end

local function KeptCount()
    local count = 0
    for _ in pairs(Kept()) do
        count = count + 1
    end
    return count
end

-- The rules ---------------------------------------------------------------------

-- A provider's name from a surface's Status, else `fallback`.
local function ProviderName(surface, fallback)
    local ok, status = Call(type(surface) == "table" and surface.Status)
    return ok and type(status) == "table" and type(status.name) == "string" and status.name or fallback
end

-- TiboHub, or nil and the line that says what is missing: TiboHub, its
-- quest functions (an older one), its quest data, or the game's quest log.
local function Hub()
    local hub = TiboHub
    if type(hub) ~= "table" then
        return nil, L["TiboHub is missing: install and enable it to sort your quests."]
    end
    local quests = hub.Quests
    if not (type(quests) == "table" and type(quests.Get) == "function" and type(quests.Sort) == "function"
            and type(quests.Followups) == "function") then
        return nil, L["This TiboHub is too old: update it to sort your quests."]
    end
    local ok, on = Call(quests.Available)
    if not (ok and on) then
        return nil, L["TiboHub has no quest data: install and enable %s to sort your quests."]
            :format(ProviderName(quests, L["a quest database addon"]))
    end
    if not LogFunctions() then
        return nil, L["The game does not show your quest log to this addon: nothing can be sorted."]
    end
    return hub
end

-- Dungeons.QuestIndex, and whether dungeon data is there (false: the empty
-- shape, and groups 2 and 3 go by the game's tag alone).
local function DungeonIndex(hub)
    local empty = { dungeon = {}, raid = {}, hidden = {}, leadsTo = {} }
    local dungeons = hub.Dungeons
    if not (type(dungeons) == "table" and type(dungeons.QuestIndex) == "function") then
        return empty, false
    end
    local okOn, on = Call(dungeons.Available)
    local ok, index = Call(dungeons.QuestIndex)
    if not (okOn and on and ok and type(index) == "table") then
        return empty, false
    end
    for key in pairs(empty) do
        if type(index[key]) ~= "table" then
            return empty, false
        end
    end
    return index, true
end

local function QuestName(hub, quest)
    local ok, info = Call(hub.Quests.Get, quest)
    return ok and type(info) == "table" and type(info.name) == "string" and info.name or L["Quest %d"]:format(quest)
end

-- `names` joined: the first three, then how many more.
local function Join(names)
    if #names <= 3 then
        return table.concat(names, ", ")
    end
    return L["%s and %d more"]:format(table.concat(names, ", ", 1, 3), #names - 3)
end

-- Whether one of log quest `id`'s rewards gains the main spec anything.
local function UpgradeReward(hub, id)
    local scores = hub.Scores
    if not (type(scores) == "table" and type(scores.Gain) == "function") then
        return false
    end
    for _, item in ipairs(RewardIds(id)) do
        local ok, gain = Call(scores.Gain, item, 1)
        if ok and type(gain) == "number" and gain > 0 then
            return true
        end
    end
    return false
end

local function ItemName(id)
    local ok, name = Call(C_Item and C_Item.GetItemNameByID, id)
    if not (ok and type(name) == "string") then
        ok, name = Call(GetItemInfo, id)
    end
    return ok and type(name) == "string" and name or L["Item %d"]:format(id)
end

-- Who a gear plan has wearing a reward of quest `id` (TiboHub.GearPlan.Quest):
-- { characters (each name once), lines (one per item: who, which, from which
-- level) }; nil when nobody, or the hub has no gear plan or no provider.
local function Planned(hub, id)
    local plan = hub.GearPlan
    local ok, list = Call(type(plan) == "table" and plan.Quest, id)
    if not (ok and type(list) == "table") then
        return nil
    end
    local characters, seen, lines = {}, {}, {}
    for _, wearer in ipairs(list) do
        local who = type(wearer) == "table" and wearer.character
        if type(who) == "string" then
            if not seen[who] then
                seen[who] = true
                characters[#characters + 1] = who
            end
            local item, level = tonumber(wearer.item), tonumber(wearer.level)
            if item then
                lines[#lines + 1] = level and L["%s plans to wear %s from level %d."]:format(who, ItemName(item), level)
                    or L["%s plans to wear %s."]:format(who, ItemName(item))
            end
        end
    end
    return characters[1] and { characters = characters, lines = lines } or nil
end

local function NonEmpty(list)
    return type(list) == "table" and list[1] ~= nil
end

-- Log entry `entry`'s group (header) and the line that explains it (nil:
-- none); sets entry.tags.
local function Classify(hub, index, entry)
    local id = entry.id
    local tag = Tag(id)
    local okGet, info = Call(hub.Quests.Get, id)
    info = okGet and type(info) == "table" and info or nil
    local okSort, _, kind = Call(hub.Quests.Sort, id)
    kind = okSort and kind or nil
    local tags = {}
    if tag == TAG_ELITE then tags[#tags + 1] = L["elite"] end
    if tag == TAG_PVP then tags[#tags + 1] = L["PvP"] end
    if kind == "event" then tags[#tags + 1] = L["event"] end
    if entry.complete then tags[#tags + 1] = L["complete"] end
    if UpgradeReward(hub, id) then tags[#tags + 1] = L["upgrade reward"] end
    entry.planned = Planned(hub, id)
    if entry.planned then tags[#tags + 1] = L["gear planned for %s"]:format(Join(entry.planned.characters)) end
    entry.tags = tags

    if Kept()[id] then
        return KEEP
    end
    if index.dungeon[id] then
        return DUNGEON, tostring(index.dungeon[id])
    end
    if index.raid[id] then
        return DUNGEON, L["Raid: %s"]:format(tostring(index.raid[id]))
    end
    if tag == TAG_DUNGEON then
        return DUNGEON, L["A dungeon quest (the game's tag)"]
    end
    if tag == TAG_RAID then
        return DUNGEON, L["A raid quest (the game's tag)"]
    end
    local leads = index.leadsTo[id]
    if NonEmpty(leads) then
        local optional, names = true, {}
        for _, lead in ipairs(leads) do
            if type(lead) == "table" then
                optional = optional and lead.optional and true or false
                names[#names + 1] = L["%s (%s)"]:format(tostring(lead.name), tostring(lead.dungeon))
            end
        end
        local line = L["Leads to %s"]:format(Join(names))
        return LEADS, optional and L["%s, optional"]:format(line) or line
    end
    if index.hidden[id] then
        return LEADS, L["A step toward %s"]:format(tostring(index.hidden[id]))
    end
    if kind == "class" or info and (info.classes or 0) ~= 0 or tag == TAG_CLASS then
        return CLASS
    end
    if kind == "profession" or info and info.skill then
        return PROFESSION
    end
    local okNext, later = Call(hub.Quests.Followups, id)
    if okNext and NonEmpty(later) then
        local names = {}
        for _, quest in ipairs(later) do
            names[#names + 1] = QuestName(hub, quest)
        end
        return CHAIN, L["Next: %s"]:format(Join(names))
    end
    if info and (NonEmpty(info.preQuestGroup) or NonEmpty(info.preQuestSingle)) then
        return CHAIN, L["Follows an earlier quest"]
    end
    return WORLD
end

-- Every quest of the log sorted into `groups`; false when the log cannot
-- be read.
local function Sort(hub)
    groups, byId = {}, {}
    for group = 1, 7 do
        groups[group] = {}
    end
    local log = ReadLog()
    if not log then
        return false
    end
    local index
    index, dungeonsKnown = DungeonIndex(hub)
    dungeonsName = not dungeonsKnown and ProviderName(hub.Dungeons, L["a dungeon database addon"]) or nil
    for _, entry in ipairs(log) do
        entry.group, entry.detail = Classify(hub, index, entry)
        table.insert(groups[entry.group], entry)
        byId[entry.id] = entry
    end
    return true
end

-- Abandoning ------------------------------------------------------------------------

local function Say(text)
    if window and window.statusLine then
        window.statusLine:SetText(text or "")
    end
end

-- The log index of quest `id` read again (indexes shift as quests go), nil
-- when it is not in the log.
local function LogIndex(id)
    for _, entry in ipairs(ReadLog() or {}) do
        if entry.id == id then
            return entry.index
        end
    end
end

-- The API family abandoning goes through (header): "C_QuestLog" when
-- C_QuestLog selects by quest ID and reads it back, "global" when
-- SelectQuestLogEntry selects by index and GetQuestLogSelection reads it
-- back; nil when neither.
local function Family()
    if C_QuestLog and C_QuestLog.SetSelectedQuest and C_QuestLog.GetSelectedQuest then
        return "C_QuestLog"
    end
    if SelectQuestLogEntry and GetQuestLogSelection then
        return "global"
    end
end

-- The quest selected in the log (its ID) through `family`, to put back
-- after; nil: none.
local function SelectedQuest(family)
    if family == "C_QuestLog" then
        local ok, id = Call(C_QuestLog.GetSelectedQuest)
        return ok and type(id) == "number" and id > 0 and id or nil
    end
    local ok, index = Call(GetQuestLogSelection)
    if not (ok and type(index) == "number" and index > 0) then
        return nil
    end
    for _, entry in ipairs(ReadLog() or {}) do
        if entry.index == index then
            return entry.id
        end
    end
end

-- Selects quest `id` in the log through `family`; true only when the
-- selection read back is that quest.
local function Select(family, id)
    if family == "C_QuestLog" then
        Call(C_QuestLog.SetSelectedQuest, id)
        local ok, now = Call(C_QuestLog.GetSelectedQuest)
        return ok and now == id
    end
    local index = LogIndex(id)
    if not (family == "global" and index) then
        return false
    end
    Call(SelectQuestLogEntry, index)
    local ok, now = Call(GetQuestLogSelection)
    return ok and now == index
end

-- SetAbandonQuest and AbandonQuest of `family` (Family's), a pair from one
-- place (header); nil when there is none.
local function AbandonFunctions(family)
    if family == "C_QuestLog" and C_QuestLog.SetAbandonQuest and C_QuestLog.AbandonQuest then
        return C_QuestLog.SetAbandonQuest, C_QuestLog.AbandonQuest
    end
    if family and SetAbandonQuest and AbandonQuest then
        return SetAbandonQuest, AbandonQuest
    end
end

-- Whether the quest the game will abandon is quest `id`, `title` as the log
-- gave it (header): C_QuestLog.GetAbandonQuest's ID, else
-- GetAbandonQuestName's name. True when the client has neither; false when
-- the answer cannot be read or names another quest.
local function TargetIs(id, title)
    if C_QuestLog and C_QuestLog.GetAbandonQuest then
        local ok, target = Call(C_QuestLog.GetAbandonQuest)
        return ok and target == id
    end
    if GetAbandonQuestName then
        local ok, name = Call(GetAbandonQuestName)
        return ok and type(title) == "string" and name == title
    end
    return true
end

-- The confirmation's accept (data = { group, quests (the IDs it named),
-- all }): abandons each quest named that passes every check (header).
local function AbandonNamed(data)
    if not (active and window and window:IsShown() and type(data) == "table" and type(data.quests) == "table") then
        return
    end
    if InCombat() then
        Say(L["In combat: nothing abandoned."])
        return
    end
    local hub = Hub()
    if not hub then
        Refresh()
        return
    end
    local family = Family()
    local set, abandon = AbandonFunctions(family)
    if not (set and abandon and Sort(hub)) then
        Say(L["The game does not let this addon abandon quests: nothing abandoned."])
        return
    end
    local before = SelectedQuest(family)
    local done, kept = {}, Kept()
    for _, id in ipairs(data.quests) do
        local entry = byId[id]
        local canAbandon = true
        if C_QuestLog and C_QuestLog.CanAbandonQuest then
            local ok, can = Call(C_QuestLog.CanAbandonQuest, id)
            canAbandon = ok and can and true or false
        end
        if entry and entry.group == data.group and data.group ~= KEEP and not kept[id] and not InCombat()
                and not (data.all and (entry.complete ~= false or entry.planned)) and canAbandon
                and Select(family, id) then
            -- (a target read back as another quest: this one skipped, nothing abandoned for it)
            if Call(set) and TargetIs(id, entry.logTitle) and Call(abandon) then
                done[#done + 1] = id
            end
        end
    end
    if before then
        Select(family, before)
    end
    pending = done[1] and done or nil
    if #done == #data.quests then
        Say(L["Abandoned %d."]:format(#done))
    else
        Say(L["Abandoned %d of %d: the others had left the log or that group, were kept, or could not be abandoned."]
            :format(#done, #data.quests))
    end
end

local function Dialog()
    StaticPopupDialogs[DIALOG] = StaticPopupDialogs[DIALOG] or {
        text = "%s",
        button1 = L["Abandon"], button2 = L["Cancel"],
        OnAccept = function(_, data) AbandonNamed(data) end,
        timeout = 0, whileDead = true, hideOnEscape = true, showAlert = true,
        preferredIndex = 3, -- (as the kit's: the game's own dialogs keep the first ones untainted)
    }
    return DIALOG
end

local function HideDialog()
    if StaticPopup_Hide and type(StaticPopupDialogs) == "table" and StaticPopupDialogs[DIALOG] then
        Call(StaticPopup_Hide, DIALOG)
    end
end

local function Label(entry)
    return entry.level and L["[%d] %s"]:format(entry.level, entry.title) or entry.title
end

-- Asks to abandon `entries` of group `group` (`all`: the group's "Abandon
-- all", whose complete quests and quests in a gear plan are left out and
-- named so): the dialog names the first NAMED, and its accept abandons only
-- those. A quest named whose reward is in a gear plan says for whom.
local function Confirm(group, entries, all)
    if not (type(StaticPopupDialogs) == "table" and StaticPopup_Show) then
        Say(L["The game's confirmation cannot be shown: nothing abandoned."])
        return
    end
    local named, leftOut, planned = {}, {}, {}
    for _, entry in ipairs(entries) do
        if all and entry.complete ~= false then -- (ready, or the game does not say)
            leftOut[#leftOut + 1] = Label(entry)
        elseif all and entry.planned then
            planned[#planned + 1] = L["%s (%s)"]:format(Label(entry), Join(entry.planned.characters))
        elseif #named < NAMED then
            named[#named + 1] = entry
        end
    end
    local more = #entries - #leftOut - #planned - #named
    if not named[1] then
        Say(L["Every quest of this group is ready to hand in, rewards planned gear, or the game does not say: nothing "
            .. "to abandon."])
        return
    end
    local lines, ids = {}, {}
    for index, entry in ipairs(named) do
        lines[index], ids[index] = Label(entry), entry.id
        if entry.planned then
            lines[index] = L["%s: rewards gear planned for %s"]:format(lines[index], Join(entry.planned.characters))
        end
    end
    local text = (#named == 1 and L["Abandon this quest? This cannot be undone."]
        or L["Abandon these %d quests? This cannot be undone."]:format(#named)) .. "\n\n" .. table.concat(lines, "\n")
    if more > 0 then
        text = text .. "\n\n" .. L["%d more are not abandoned now: abandon them in another click."]:format(more)
    end
    if leftOut[1] then
        text = text .. "\n\n" .. L["Left out, ready to hand in or not known: %s"]:format(table.concat(leftOut, ", "))
    end
    if planned[1] then
        text = text .. "\n\n" .. L["Left out, rewarding gear planned for a character: %s"]
            :format(table.concat(planned, ", "))
    end
    local ok, dialog = Call(StaticPopup_Show, Dialog(), text, nil, { group = group, quests = ids, all = all })
    if not (ok and dialog) then
        Say(L["The game's confirmation cannot be shown: nothing abandoned."])
        return
    end
    Say(L["Confirm in the dialog to abandon."])
end

-- Marks or unmarks `entry` as kept for later.
local function SetKept(entry, on)
    Kept()[entry.id] = on and true or nil
    Refresh()
    if ns.Redraw then
        ns.Redraw()
    end
end

-- The window ----------------------------------------------------------------------

local GROUPS = {
    { title = L["Keep for later"], note = L["Quests you marked to keep. Unmark one to abandon it."] },
    { title = L["Dungeon and raid"], note = L["Quests done inside a dungeon or a raid."] },
    { title = L["Leads to a dungeon"], note = L["Steps and breadcrumbs of a dungeon's or a raid's quest."] },
    { title = L["Class"], note = L["Your class's quests."] },
    { title = L["Profession"], note = L["Quests of a profession or a skill."] },
    { title = L["Chain"], note = L["Quests that lead to others, or follow an earlier one."] },
    { title = L["Open world"], note = L["Everything else."] },
}

-- Puts `row`'s text `text` `top` down, its right end before Keep at the same
-- height (both ends' points at one height: a TOPLEFT and a RIGHT would give
-- the text a height of their own). Keep, 18 tall, sits (ROW_H - 18) / 2 down.
local function Place(row, text, top)
    local keepTop = -(ROW_H - 18) / 2
    text:ClearAllPoints()
    text:SetPoint("TOPLEFT", 6, top)
    text:SetPoint("TOPRIGHT", row.keep, "TOPLEFT", -8, top - keepTop)
end

-- A row of card `card`: the level and name, the line that explains its
-- group and its tags, Keep, and Abandon (none in Keep for later). Its entry
-- is row.entry.
local function Row(card, group)
    local row = CreateFrame("Frame", nil, card)
    row:SetSize(column - 16, ROW_H)
    row:EnableMouse(true)
    row:SetScript("OnEnter", Kit.ShowTip)
    row:SetScript("OnLeave", Kit.HideTip)
    if group ~= KEEP then
        row.abandon = Kit.FlatButton(row, 76, L["Abandon"], function()
            if row.entry then
                Confirm(group, { row.entry })
            end
        end, "danger")
        Kit.SetLabel(row.abandon, L["Abandon"], 76)
        row.abandon:SetPoint("RIGHT", -4, 0)
        row.abandon.tipTitle = L["Abandon"]
        row.abandon.tipText = L["Asks first, naming the quest. It cannot be undone."]
    end
    row.keep = Kit.Check(row, L["Keep"], function(_, on)
        if row.entry then
            SetKept(row.entry, on)
        end
    end)
    -- (in the same place on every row, Abandon's or not)
    row.keep:SetPoint("RIGHT", -(4 + 76 + 10), 0)
    row.keep.tipTitle = L["Keep for later"]
    row.keep.tipText = L["Moves the quest to Keep for later, on this character, where it cannot be abandoned. "
        .. "Uncheck it to put it back."]
    row.name = Kit.Text(row, "GameFontHighlight", Kit.C_TEXT)
    row.detail = Kit.Text(row, "GameFontHighlightSmall", Kit.C_MUTED)
    for index, text in ipairs({ row.name, row.detail }) do
        Place(row, text, index == 1 and -3 or -19)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
    end
    return row
end

local function Fill(row, entry)
    row.entry = entry
    row.name:SetText(Label(entry))
    local parts = {}
    if entry.detail then
        parts[1] = entry.detail
    end
    for _, tag in ipairs(entry.tags or {}) do
        parts[#parts + 1] = tag
    end
    row.detail:SetText(table.concat(parts, " · "))
    -- (a name alone sits in the row's middle)
    Place(row, row.name, parts[1] and -3 or -11)
    row.keep:SetOn(entry.group == KEEP)
    row.tipTitle, row.tipText = entry.title, table.concat(parts, "\n")
    if entry.planned and entry.planned.lines[1] then
        row.tipText = row.tipText .. "\n" .. table.concat(entry.planned.lines, "\n")
    end
end

-- Draws `groups` in the cards, or the line that says what is missing.
local function Draw(missing)
    drawn, drawnMissing = true, missing
    local content = window.scroll.content
    window.missing:SetShown(missing ~= nil)
    window.missing:SetText(missing or "")
    local quiet = missing == nil and not dungeonsKnown
    window.quiet:SetShown(quiet)
    window.quiet:SetText(quiet and L["Dungeon chains are not known: install and enable %s to see which quests lead to "
        .. "a dungeon. Dungeon and raid quests go by the game's own tags."]:format(dungeonsName or "") or "")
    local start = quiet and math.max(12, window.quiet:GetStringHeight() or 12) + 16 or 0 -- (under the quiet line)
    window.empty:SetPoint("TOPLEFT", 6, -(start + 8))
    local y, any = start, false
    for group, card in ipairs(window.cards) do
        local list = missing == nil and groups[group] or {}
        card:SetShown(list[1] ~= nil)
        if list[1] then
            any = true
            card.title:SetText(L["%s (%d)"]:format(GROUPS[group].title, #list))
            local top = NOTE_Y + math.max(12, card.note:GetStringHeight() or 12) + 6
            for index, entry in ipairs(list) do
                card.rows[index] = card.rows[index] or Row(card, group)
                local row = card.rows[index]
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", 8, -(top + (index - 1) * ROW_H))
                Fill(row, entry)
                row:Show()
            end
            for index = #list + 1, #card.rows do
                card.rows[index]:Hide()
                card.rows[index].entry = nil
            end
            local height = top + #list * ROW_H + 8
            card:SetHeight(height)
            card:ClearAllPoints()
            card:SetPoint("TOPLEFT", 0, -y)
            y = y + height + GAP
        end
    end
    window.empty:SetShown(missing == nil and not any)
    if missing or not any then
        y = start + 40
    end
    content:SetHeight(y)
    window.scroll:Fit(y)
end

-- Sorts the log again and draws it; only while the window shows.
function Refresh()
    if not (window and window:IsShown()) then
        return
    end
    local hub, missing = Hub()
    if hub and not Sort(hub) then
        hub, missing = nil, L["The game does not show your quest log to this addon: nothing can be sorted."]
    end
    if not hub then
        groups, byId = {}, {}
    end
    Draw(missing)
end

-- A quest log event: draws again, then says how many of the quests the
-- last accept abandoned are still in the log. Abandons nothing.
local function LogChanged()
    Refresh()
    if pending then
        local still = 0
        for _, id in ipairs(pending) do
            if byId[id] then
                still = still + 1
            end
        end
        Say(L["Abandoned %d: %d still in your log."]:format(#pending, still))
        pending = nil
    end
end

local function Unregister()
    if events then
        for _, event in ipairs(EVENTS) do
            pcall(events.UnregisterEvent, events, event)
        end
    end
end

-- Lays the window out at `width` by `height`: the list as wide and as tall
-- as it allows (its scroll bar ending above the status bar, clear of the
-- grip), its texts, cards, notes and rows as wide, then the last draw again
-- (a note's lines change with its width). Reads nothing of the game.
local function Layout(width, height)
    column = width - 2 * PAD - BAR
    local scroll = window.scroll
    scroll:SetSize(column, height - TOP - Kit.FOOTER - GAP)
    scroll.content:SetWidth(column)
    for _, name in ipairs({ "missing", "quiet", "empty" }) do
        window[name]:SetWidth(column - 12)
    end
    for _, card in ipairs(window.cards) do
        card:SetWidth(column)
        card.note:SetWidth(column - 28)
        for _, row in ipairs(card.rows) do
            row:SetWidth(column - 16)
        end
    end
    if drawn then
        Draw(drawnMissing)
    else
        scroll:Fit() -- (the game's OnSizeChanged would too; the offline mock runs none)
    end
end

local function Build()
    window = Kit.Shell("TiboQoLQuestTypesFrame", { width = WIDTH, height = HEIGHT, title = module.title,
        icon = ns.ICON, status = true, resize = { minWidth = MIN_WIDTH, minHeight = MIN_HEIGHT, maxWidth = MAX_SIZE,
            maxHeight = MAX_SIZE, onResize = function(_, width, height) Layout(width, height) end } })
    local scroll = Kit.Scroll(window, 48)
    scroll:SetPoint("TOPLEFT", PAD, -TOP)
    window.scroll = scroll
    local content = scroll.content
    for _, name in ipairs({ "missing", "quiet", "empty" }) do
        local text = Kit.Text(content, name == "missing" and "GameFontHighlight" or "GameFontHighlightSmall",
            name == "missing" and Kit.C_EMPTY or Kit.C_MUTED)
        text:SetPoint("TOPLEFT", 6, -8)
        text:SetJustifyH("LEFT")
        window[name] = text
    end
    window.empty:SetText(L["Your quest log is empty."])
    window.quiet:Hide()
    window.cards = {}
    for group, info in ipairs(GROUPS) do
        local card = Kit.Card(content, column, 100, info.title)
        card.note = Kit.Text(card, "GameFontHighlightSmall", Kit.C_MUTED)
        card.note:SetPoint("TOPLEFT", 14, -NOTE_Y)
        card.note:SetJustifyH("LEFT")
        card.note:SetText(info.note)
        card.rows = {}
        if group ~= KEEP then
            card.all = Kit.FlatButton(card, 100, L["Abandon all"], function()
                if groups[group] and groups[group][1] then
                    Confirm(group, groups[group], true)
                end
            end, "danger")
            Kit.SetLabel(card.all, L["Abandon all"], 100)
            card.all:SetPoint("TOPRIGHT", -8, -6)
            card.all.tipTitle = L["Abandon all"]
            card.all.tipText = L["Asks first, naming every quest it will abandon; quests ready to hand in or rewarding "
                .. "planned gear are left out. It cannot be undone."]
            card.title:SetPoint("TOPRIGHT", card.all, "TOPLEFT", -8, -6) -- (the title's 12 down, less the button's 6)
            card.title:SetJustifyH("LEFT")
            card.title:SetWordWrap(false)
        end
        card:Hide()
        window.cards[group] = card
    end
    Layout(window:GetWidth(), window:GetHeight()) -- (the size saved, if any, is the window's already)
    events = CreateFrame("Frame")
    events:SetScript("OnEvent", function() LogChanged() end)
    window:SetScript("OnHide", function()
        Unregister()
        HideDialog()
        pending = nil
        Say("")
    end)
    module.window = window
end

-- Opens the window and keeps it up to date while it shows (no refresh while
-- hidden: Followups' first call walks every quest).
local function Open()
    if not (active and ns.loaded) then
        return
    end
    if not window then
        Build()
    end
    window:Show()
    for _, event in ipairs(EVENTS) do
        pcall(events.RegisterEvent, events, event)
    end
    Refresh()
end
module.Command = Open

-- The module ------------------------------------------------------------------

function module.Enable()
    active = true
end

function module.Disable()
    active = false
    Unregister()
    HideDialog()
    pending = nil
    if window then
        window:Hide()
    end
end

function module.Rows()
    return {
        { L["Quest types"], L["Opens the window that sorts the quests in your log. Also /tibo qol quests."],
            function() return active and L["Open"] or L["Off"] end,
            function() Open() end, action = true },
        { L["Quests kept"], L["The quests you keep for later, on this character. A click forgets them all, so they go "
            .. "back to their groups."],
            function()
                local count = KeptCount()
                return count > 0 and L["Forget %d"]:format(count) or L["None"]
            end,
            function()
                ns.Character().questTypesKeep = nil
                Refresh()
            end, action = true },
    }
end

ns.AddModule(module)
