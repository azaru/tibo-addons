-- The quest leftovers module: a window of its own (/tibo qol items, or the
-- row on its page) listing the items in the bags (bags 0 to 4: never the
-- bank, never what is worn) that old quests left behind, in four groups,
-- each item with its icon, name, count and the quests that explain why it
-- is there:
--   1 Leftovers: every quest that uses it is done, none can be repeated and
--     no quest gives it as a reward; and the item is only a quest's: its
--     game class is Quest (12) and it has no auction price where prices can
--     be read (Prices.Ok). A vendor price is never asked: an item vendors
--     seem to pay nothing for may still be food, drink or a tool. Deleted
--     with no question: "Delete next" or the row's button, one stack per
--     click.
--   2 Doubtful: a quest that uses it is not done (abandoned or never taken,
--     the game does not say which), can be repeated, is not in the quest
--     data, or a quest gives it as a reward (keys, totems and attunement
--     items land here, never in 1); or its quests meet 1's rule but the item
--     is not shown to be only a quest's (meat, cloth, a potion a quest once
--     asked for: any class but Quest), said on one more line. A row's delete
--     asks the game's own confirmation; no bulk button.
--   3 Starts a quest: it begins a quest neither done nor in the log.
--     Information only, no delete. Tested before 2, which it also fits.
--   4 No known use: no quest uses it or gives it, its game class is Quest
--     (12), or Key (13) or Miscellaneous (15) with no vendor price, it has
--     no Use effect, teaches no spell and has no auction price where prices
--     can be read. Narrow on purpose: it only rules out the uses known, it
--     does not prove the item useless. A row's delete asks as in 2.
-- An item whose quest is in the log, and every other item, is not listed;
-- nor is one for which any answer of a rule cannot be read (unknown is
-- never taken for "no"), nor a reagent or a tool of a recipe of a
-- profession this character has: its crafting professions, gathering ones
-- left out (Crafting.Professions), their recipes (Recipes) and reagents
-- (Recipe), and each recipe's tools by name as the game reports them
-- (C_TradeSkillUI.GetRecipeRequirements; an engineer's Gyromatic
-- Micro-Adjustor). Without that data, or while it loads, items are listed
-- as if it said no. A class spell's tool (a rogue's Thieves' Tools for
-- Pick Lock) is in no surface and no game call this module knows: Keep
-- hides it.
-- A row's tooltip is the game's own for that bag slot (else for the item's
-- link), then why it is in its group, every quest that uses it (its level,
-- what the item is to it, done or not), the quests that give it, its
-- vendor and auction prices as read and how many are in the bags; all of
-- it read in the refresh, not on hover. Not tested in game.
-- The window's size is the kit's (Kit.Shell's `resize`): its base size until
-- the player drags its grip, then the size saved; the list, its cards and
-- their rows as wide as the window, the list as tall (Layout).
-- The quest data comes from TiboHub (`Items`, `Quests`, `Prices`,
-- `Crafting`: an optional dependency, looked up only when the window opens
-- or refreshes); without it, or without its quest data, or
-- with quest data that cannot list every quest (Items.QuestUsesComplete not
-- true: an objective of an unfinished quest would look unused), or without
-- the game's quest flags, the window shows one line saying what is missing
-- and nothing else. Items.QuestUses walks every quest on its first call of a session, so it
-- runs only while the window shows, never at load.
--
-- Deleting is irreversible, so it happens only inside the handler of the
-- player's click (or the game's dialog's own Yes), never from an event or
-- a timer, and each click checks first: the item is still in that group,
-- the cursor holds nothing and no spell awaits its target, the slot still
-- holds the item (else it is looked for again, as Disenchant.lua does) and
-- is readable and not locked; once picked up, the cursor holds that item
-- ID (GetCursorInfo), else ClearCursor and nothing is deleted. Groups 2 and
-- 4 then show the dialog the game shows for an item dropped out of the
-- bags, picked as Blizzard's DELETE_ITEM_CONFIRM handler for this client
-- picks it (Blizzard_Game, Camelot and Mainline EventImplementation.lua, in
-- Gethe/wow-ui-source, branch "forever"): DELETE_GOOD_ITEM or
-- DELETE_GOOD_QUEST_ITEM (typing DELETE) for rare and better but heirlooms,
-- else DELETE_ITEM or DELETE_QUEST_ITEM; with no data their Yes runs
-- DeleteCursorItem and their No ClearCursor (GameDialogDefs.lua there). The
-- quest variant is taken for game class Quest. A dialog this client does not
-- define is replaced by one of this module's, in the shape of the kit's
-- reload dialog: its Yes deletes only while the cursor still holds the item.
-- Questie hooks StaticPopup_Show for "DELETE_ITEM" on this client
-- (Modules/EventHandler/QuestEventHandler.lua:120); RXPGuides picks up and
-- calls DeleteCursorItem from a click (InventoryManager.lua:889). Not tested
-- in game: any of it.
--
-- Settings, in TiboQoLDB.modules.questItems (Core.lua):
--   enabled = whether the module is on (default true)
-- Per character, in TiboQoLCharDB:
--   questItemsKeep = { [itemID] = true }: items the player chose to keep,
--     hidden from every group (nil: none)
-- License: GPL-3.0-or-later.
local _, ns = ...
local Kit, L = TiboKit, ns.L

local CALLER = "TiboQoL" -- (the name TiboHub.Prices passes on)
local WIDTH, HEIGHT, PAD, GAP = 560, 560, 14, 10 -- its base size
-- The least size: a row's name and reasons still a few words before Keep
-- and Delete, and a card with a row or two; no limit but the screen past it.
local MIN_WIDTH, MIN_HEIGHT, MAX_SIZE = 420, 320, 4000
local BAR = 10 -- room for the scroll bar
local TOP = Kit.HEADER + 10
local ROW_H, ICON = 34, 26
local NOTE_Y = 40 -- a group's note, under its card's rule
local QUALITY_RARE, QUALITY_HEIRLOOM = 3, 7
local CLASS_QUEST, CLASS_KEY, CLASS_MISC = 12, 13, 15
local GOLD = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
local SILVER = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
local COPPER = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"
local OWN_DIALOG = "TIBOQOL_DELETE_ITEM" -- (its key in StaticPopupDialogs)
-- Events, as registered on this client: BAG_UPDATE_DELAYED by RXPGuides
-- (RXPGuides.lua:1301), QUEST_LOG_UPDATE by Questie
-- (QuestieValidateGameCache.lua:159), QUEST_TURNED_IN and QUEST_REMOVED by
-- Questie (EventHandler.lua:205).
local EVENTS = { "BAG_UPDATE_DELAYED", "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "QUEST_REMOVED" }

local module = { key = "questItems", command = "items", defaults = { enabled = true } }
module.title = L["Quest leftovers"]
module.summary = L["Old quest items"]
module.description = L["A window listing what old quests left in your bags: items of quests you have done, items "
    .. "of quests not done or that a quest gives, items that begin a quest, and odd items with no known use. "
    .. "Leftovers go in one click each; anything doubtful asks the game's own confirmation first. Needs TiboHub "
    .. "and its quest data. Also /tibo qol items."]

local active, window, events
local column = WIDTH - 2 * PAD - BAR -- the list's width, from the window's (Layout)
local drawn, drawnMissing -- whether Draw ran, and its `missing`: drawn again at another width
-- What the last refresh found, per group (1 to 4): { entry, ... }, an
-- entry { id, name, icon, count, quality, classID, bag, slot, reasons,
-- why (one sentence), quests (a line per quest that uses it), rewards (a
-- line per quest that gives it), sell (vendor price), auction (auction
-- price; each price nil when not known) }.
local found = { {}, {}, {}, {} }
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

local function ItemAt(bag, slot)
    local ok, id = Call(C_Container and C_Container.GetContainerItemID or GetContainerItemID, bag, slot)
    return ok and id or nil
end

local function Slots(bag)
    local ok, count = Call(C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots, bag)
    return ok and tonumber(count) or 0
end

-- What bag `bag`, slot `slot` holds: { count, locked, quality, icon }; nil
-- when it cannot be read. C_Container's table, else the older function's
-- answers (icon, count, locked, quality).
local function SlotInfo(bag, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local ok, info = Call(C_Container.GetContainerItemInfo, bag, slot)
        if ok and type(info) == "table" then
            return { count = tonumber(info.stackCount) or 1, locked = info.isLocked and true or false,
                quality = info.quality, icon = info.iconFileID }
        end
        return nil
    end
    local ok, icon, count, locked, quality = Call(GetContainerItemInfo, bag, slot)
    if ok and icon then
        return { count = tonumber(count) or 1, locked = locked and true or false, quality = quality, icon = icon }
    end
end

-- The bag and slot of the first stack of item `id` in bags 0 to 4.
local function Find(id)
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, Slots(bag) do
            if ItemAt(bag, slot) == id then
                return bag, slot
            end
        end
    end
end

-- Item `id`'s name, quality and vendor price (copper) from GetItemInfo,
-- each nil while the game has not got the item yet.
local function ItemInfo(id)
    local ok, name, _, quality, _, _, _, _, _, _, _, sell = Call(C_Item and C_Item.GetItemInfo or GetItemInfo, id)
    if not ok then
        return nil
    end
    return name, quality, name and sell or nil
end

local function ItemName(id)
    local name = ItemInfo(id)
    if not name then
        local ok, value = Call(C_Item and C_Item.GetItemNameByID, id)
        name = ok and value or nil
    end
    return type(name) == "string" and name or L["Item %d"]:format(id)
end

-- Item `id`'s game class (12 quest, 13 key, 15 miscellaneous), nil when
-- unknown. GetItemInfoInstant: RXPGuides (InventoryManager.lua:20).
local function ItemClass(id)
    local ok, _, _, _, _, _, classID = Call(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant, id)
    return ok and type(classID) == "number" and classID or nil
end

-- Whether quest `quest` is done (nil: unknown). IsQuestFlaggedCompleted:
-- RXPGuides (functions.lua:362).
local function DoneFunction()
    return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted
end

local function Done(quest)
    local ok, done = Call(DoneFunction(), quest)
    if not ok then
        return nil
    end
    return done and true or false
end

-- Whether quest `quest` is in the log (nil: unknown): C_QuestLog.IsOnQuest
-- (RXPGuides, functions.lua:418), else the log index of it
-- (GetLogIndexForQuestID, functions.lua:429; the older GetQuestLogIndexByID).
local function LogFunction()
    if C_QuestLog and C_QuestLog.IsOnQuest then
        return C_QuestLog.IsOnQuest, false
    end
    return C_QuestLog and C_QuestLog.GetLogIndexForQuestID or GetQuestLogIndexByID, true
end

local function InLog(quest)
    local fn, byIndex = LogFunction()
    local ok, answer = Call(fn, quest)
    if not ok then
        return nil
    end
    if byIndex then
        return type(answer) == "number" and answer > 0
    end
    return answer and true or false
end

local function Kept()
    local character = ns.Character()
    if type(character.questItemsKeep) ~= "table" then
        character.questItemsKeep = {}
    end
    return character.questItemsKeep
end

local function KeptCount()
    local count = 0
    for _ in pairs(Kept()) do
        count = count + 1
    end
    return count
end

-- The rules ---------------------------------------------------------------------

-- TiboHub, or nil and the line that says what is missing: TiboHub, its
-- quest functions (an older one), its quest data, a list of every quest,
-- or the game's quest flags.
local function Hub()
    local hub = TiboHub
    if type(hub) ~= "table" then
        return nil, L["TiboHub is missing: install and enable it to see what old quests left in your bags."]
    end
    local items, quests = hub.Items, hub.Quests
    if not (type(items) == "table" and type(quests) == "table" and type(items.QuestUses) == "function"
            and type(items.QuestUsesComplete) == "function" and type(quests.Rewarding) == "function"
            and type(quests.Get) == "function") then
        return nil, L["This TiboHub is too old: update it to see what old quests left in your bags."]
    end
    local ok, status = Call(quests.Status)
    local name = ok and type(status) == "table" and type(status.name) == "string" and status.name
        or L["a quest database addon"]
    local okItems, itemsOn = Call(items.Available)
    local okQuests, questsOn = Call(quests.Available)
    if not (okItems and itemsOn and okQuests and questsOn) then
        return nil, L["TiboHub has no quest data: install and enable %s to see what old quests left in your bags."]
            :format(name)
    end
    local okAll, all = Call(items.QuestUsesComplete)
    if not (okAll and all == true) then
        return nil, L["This quest data cannot list every quest: update %s to see what old quests left in your bags."]
            :format(name)
    end
    if not (DoneFunction() and LogFunction()) then
        return nil, L["The game does not say which quests are done or in your log: nothing can be sorted."]
    end
    return hub
end

local function QuestName(quest, info)
    return info and type(info.name) == "string" and info.name or L["Quest %d"]:format(quest)
end

-- The quest's name with its level, when the data knows it.
local function QuestLabel(quest, info)
    local level = info and tonumber(info.questLevel)
    if level and level > 0 then
        return L["%s (level %d)"]:format(QuestName(quest, info), level)
    end
    return QuestName(quest, info)
end

-- What the item is to a quest that uses it, per QuestUses role, in order.
local ROLES = { "objective", "provided", "needed", "starts", "related" }
local ROLE_TEXT = {
    objective = L["needed as an objective"],
    provided = L["given by the quest"],
    needed = L["needed for the quest"],
    starts = L["starts it"],
    related = L["related"],
}

-- `names` joined: the first three, then how many more.
local function Join(names)
    if #names <= 3 then
        return table.concat(names, ", ")
    end
    return L["%s and %d more"]:format(table.concat(names, ", ", 1, 3), #names - 3)
end

-- Whether this character's class and race may take quest `info` (Get's);
-- nil when not known. Masks as TiboGearRoute builds them (Core.lua's
-- Player): RaceMask, else the race's bit; the class's bit.
local function MayTake(hub, info)
    local okC, _, _, classId = Call(UnitClass, "player")
    local okR, _, _, raceId = Call(UnitRace, "player")
    if not (okC and okR and type(classId) == "number" and type(raceId) == "number"
            and type(hub.Quests.MaskAllows) == "function") then
        return nil
    end
    local okM, raceMask = Call(hub.Quests.RaceMask, raceId)
    raceMask = okM and raceMask or 2 ^ (raceId - 1)
    local okA, raceOk = Call(hub.Quests.MaskAllows, info.races, raceMask)
    local okB, classOk = Call(hub.Quests.MaskAllows, info.classes, 2 ^ (classId - 1))
    if not (okA and okB) then
        return nil
    end
    return raceOk and classOk and true or false
end

-- Quest `state` ({ done, info }) for this character, in words.
local function StateText(hub, state)
    if not state.info then
        return L["not in the quest data"]
    elseif state.info.repeatable then
        return L["can be repeated"]
    elseif state.done then
        return L["done"]
    end
    local may = MayTake(hub, state.info)
    if may then
        return L["not done, open to you"]
    elseif may == false then
        return L["not done, not for your class or race"]
    end
    return L["not done"]
end

-- Whether item `id` has no auction price where prices can be read (true
-- when the hub has no prices or says they are off: the rule goes without
-- them); false when a price is known, or asking whether prices are on or
-- reading the price fails.
local function NoAuctionPrice(hub, id)
    local prices = hub.Prices
    if not (type(prices) == "table" and type(prices.Ok) == "function") then
        return true
    end
    local okPrices, pricesOn = Call(prices.Ok)
    if not okPrices then
        return false
    end
    if not pricesOn then
        return true
    end
    local okPrice, price = Call(prices.Price, CALLER, id)
    return okPrice and not price
end

-- Item `id`'s auction price, for the tooltip; nil when prices are off or
-- cannot be read, or none is known.
local function AuctionPrice(hub, id)
    local prices = hub.Prices
    if not (type(prices) == "table" and type(prices.Ok) == "function") then
        return nil
    end
    local okPrices, pricesOn = Call(prices.Ok)
    if not (okPrices and pricesOn) then
        return nil
    end
    local okPrice, price = Call(prices.Price, CALLER, id)
    return okPrice and type(price) == "number" and price or nil
end

-- Whether item `id` is only a quest's, for group 1 (header): its game class
-- is Quest and it has no auction price. False when any of it cannot be read.
local function QuestOnly(hub, id)
    return ItemClass(id) == CLASS_QUEST and NoAuctionPrice(hub, id)
end

-- A recipe's tools by name, as the game reports them:
-- C_TradeSkillUI.GetRecipeRequirements' Totem entries, as SkillUp Forever
-- reads them (Core/Live.lua:23). Not tested in game, nor whether it answers
-- with the profession window closed (none then: the tool stays listed).
local function RecipeTools(recipe, names)
    local trade, kinds = C_TradeSkillUI, Enum and Enum.RecipeRequirementType
    local totem = type(kinds) == "table" and kinds.Totem
    if not (type(trade) == "table" and totem ~= nil) then
        return
    end
    local ok, requirements = Call(trade.GetRecipeRequirements, recipe)
    for _, requirement in ipairs(ok and type(requirements) == "table" and requirements or {}) do
        if type(requirement) == "table" and requirement.type == totem and type(requirement.name) == "string" then
            names[requirement.name] = true
        end
    end
end

-- What the recipes of this character's professions take: { reagents =
-- { [itemID] = true }, tools = { [name] = true } }; nil when TiboHub cannot
-- say (no crafting data, its functions missing, still loading, or the
-- first call failing).
local function CraftItems(hub)
    local crafting = hub.Crafting
    if not (type(crafting) == "table" and type(crafting.Professions) == "function"
            and type(crafting.Recipes) == "function" and type(crafting.Recipe) == "function") then
        return nil
    end
    local ok, professions = Call(crafting.Professions, { steps = 1, recipes = 1 })
    if not (ok and type(professions) == "table") then
        return nil
    end
    local items = { reagents = {}, tools = {} }
    for _, profession in ipairs(professions) do
        -- (Recipes without a skill line lists every profession's)
        local line = type(profession) == "table" and profession.skillLineID
        local okRecipes, recipes = false, nil
        if type(line) == "number" then
            okRecipes, recipes = Call(crafting.Recipes, line)
        end
        for _, recipe in ipairs(okRecipes and type(recipes) == "table" and recipes or {}) do
            local okRecipe, data = Call(crafting.Recipe, recipe)
            local reagents = okRecipe and type(data) == "table" and data.reagents
            for _, reagent in ipairs(type(reagents) == "table" and reagents or {}) do
                if type(reagent) == "table" and type(reagent.itemID) == "number" then
                    items.reagents[reagent.itemID] = true
                end
            end
            RecipeTools(recipe, items.tools)
        end
    end
    return items
end

-- Whether item `id` is a reagent or a tool of `crafts` (CraftItems').
local function ForCrafts(crafts, id)
    return crafts ~= nil and (crafts.reagents[id] or crafts.tools[ItemName(id)]) and true or false
end

-- The tooltip's line for each quest giving item `id` (`rewarding`): its
-- name and level, and whether it is in the log, done or not.
local function RewardLines(hub, rewarding)
    local lines = {}
    for _, quest in ipairs(rewarding) do
        local ok, info = Call(hub.Quests.Get, quest)
        info = ok and type(info) == "table" and info or nil
        local text
        if InLog(quest) then
            text = L["in your log"]
        else
            local done = Done(quest)
            text = done == nil and L["not known"] or StateText(hub, { done = done, info = info })
        end
        lines[#lines + 1] = L["%s: %s"]:format(QuestLabel(quest, info), text)
    end
    return lines
end

-- The group of item `id`, with quest uses `uses` (QuestUses'), given the
-- quests `rewarding` it, its reasons and its tooltip's lines ({ why,
-- quests, rewards }); nil when not listed.
local function ByQuests(hub, id, uses, rewarding)
    local roles, order = {}, {} -- quest -> { role = true }; the quests in order
    for _, use in ipairs(uses) do
        if type(use) == "table" and type(use.quest) == "number" then
            if not roles[use.quest] then
                roles[use.quest] = {}
                order[#order + 1] = use.quest
            end
            roles[use.quest][use.role or "related"] = true
        end
    end
    if not order[1] then
        return nil
    end
    local states = {} -- quest -> { done, info }
    for _, quest in ipairs(order) do
        local inLog, done = InLog(quest), Done(quest)
        if inLog ~= false or done == nil then
            return nil -- (in the log, or unknown)
        end
        local ok, info = Call(hub.Quests.Get, quest)
        if not ok then
            return nil
        end
        states[quest] = { done = done, info = type(info) == "table" and info or nil }
    end

    local detail = { quests = {}, rewards = RewardLines(hub, rewarding) }
    for _, quest in ipairs(order) do
        local state = states[quest]
        state.text = StateText(hub, state)
        local words = {}
        for _, role in ipairs(ROLES) do
            if roles[quest][role] then
                words[#words + 1] = ROLE_TEXT[role]
            end
        end
        detail.quests[#detail.quests + 1] = L["%s: %s; %s"]:format(QuestLabel(quest, state.info),
            table.concat(words[1] and words or { ROLE_TEXT.related }, ", "), state.text)
    end

    local starts = {}
    for _, quest in ipairs(order) do
        if roles[quest].starts and not states[quest].done then
            starts[#starts + 1] = QuestName(quest, states[quest].info)
        end
    end
    if starts[1] then
        detail.why = L["It begins a quest you have not done."]
        return 3, { L["Begins %s"]:format(Join(starts)) }, detail
    end

    local leftover, open = not rewarding[1], false
    local done = {}
    for _, quest in ipairs(order) do
        local state = states[quest]
        if not (state.done and state.info and not state.info.repeatable) then
            leftover, open = false, true
        end
        done[#done + 1] = QuestName(quest, state.info)
    end
    local ordinary = false
    if leftover and not QuestOnly(hub, id) then
        leftover, ordinary = false, true
    end
    if leftover then
        detail.why = L["Every quest that uses it is done and none can be repeated; it is a quest item with no "
            .. "auction price, and no quest gives it."]
        return 1, { L["Done: %s"]:format(Join(done)) }, detail
    end

    local reasons, why = {}, {}
    for _, quest in ipairs(order) do
        reasons[#reasons + 1] = L["%s: %s"]:format(QuestName(quest, states[quest].info), states[quest].text)
    end
    if open then
        why[#why + 1] = L["A quest that uses it is not done, can be repeated or is not in the quest data."]
    end
    if rewarding[1] then
        local names = {}
        for _, quest in ipairs(rewarding) do
            local ok, info = Call(hub.Quests.Get, quest)
            names[#names + 1] = QuestName(quest, ok and type(info) == "table" and info or nil)
        end
        reasons[#reasons + 1] = L["A quest gives it: %s"]:format(Join(names))
        why[#why + 1] = L["A quest gives it as a reward."]
    end
    if ordinary then
        reasons[#reasons + 1] = L["It may be an ordinary item, one that can be sold or used."]
        why[#why + 1] = L["Its quests are done, but it is not shown to be only a quest's (game class Quest, no "
            .. "auction price): it may be an ordinary item."]
    end
    detail.why = table.concat(why, " ")
    return 2, reasons, detail
end

-- Whether item `id`, which no quest uses or gives, is in group 4 (header).
local function NoKnownUse(hub, id)
    local class = ItemClass(id)
    if class ~= CLASS_QUEST then
        if class ~= CLASS_KEY and class ~= CLASS_MISC then
            return false
        end
        local _, _, sell = ItemInfo(id)
        if sell ~= 0 then
            return false -- (a price, or not known)
        end
    end
    -- A Use effect: GetItemSpell, RXPGuides (InventoryManager.lua:24).
    local ok, spellName, spellId = Call(C_Item and C_Item.GetItemSpell or GetItemSpell, id)
    if not ok or spellName or spellId then
        return false
    end
    local okTeach, teaches = Call(hub.Items.TeachesSpell, id)
    if not okTeach or teaches then
        return false
    end
    return NoAuctionPrice(hub, id)
end

-- The group item `id` goes in (1 to 4), the lines that explain it and its
-- tooltip's ({ why, quests, rewards }); nil when it is not listed.
local function Classify(hub, id)
    local okUses, uses = Call(hub.Items.QuestUses, id)
    local okGiven, rewarding = Call(hub.Quests.Rewarding, id)
    if not (okUses and okGiven) then
        return nil
    end
    rewarding = type(rewarding) == "table" and rewarding or {}
    if type(uses) == "table" and uses[1] then
        return ByQuests(hub, id, uses, rewarding)
    end
    if rewarding[1] or not NoKnownUse(hub, id) then
        return nil
    end
    local reason = L["No quest uses it; no use, sale or auction price known."]
    return 4, { reason }, { why = reason, quests = {}, rewards = {} }
end

-- Every item of bags 0 to 4 sorted into `found`, kept items and the
-- reagents and tools of this character's professions left out.
local function Scan(hub)
    local items, order = {}, {} -- id -> entry; ids in bag order
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, Slots(bag) do
            local id = ItemAt(bag, slot)
            if type(id) == "number" then
                local info = SlotInfo(bag, slot) or {}
                local entry = items[id]
                if not entry then
                    entry = { id = id, count = 0, bag = bag, slot = slot, quality = info.quality, icon = info.icon }
                    items[id] = entry
                    order[#order + 1] = id
                end
                entry.count = entry.count + (info.count or 1)
            end
        end
    end
    found = { {}, {}, {}, {} }
    local kept, crafts = Kept(), CraftItems(hub)
    for _, id in ipairs(order) do
        if not (kept[id] or ForCrafts(crafts, id)) then
            local group, reasons, detail = Classify(hub, id)
            if group then
                local entry = items[id]
                local _, quality, sell = ItemInfo(id)
                entry.name, entry.reasons, entry.classID = ItemName(id), reasons, ItemClass(id)
                entry.why, entry.quests, entry.rewards = detail.why, detail.quests, detail.rewards
                entry.sell, entry.auction = sell, AuctionPrice(hub, id)
                entry.quality = entry.quality or quality
                if not entry.icon then
                    local ok, icon = Call(C_Item and C_Item.GetItemIconByID or GetItemIcon, id)
                    entry.icon = ok and icon or nil
                end
                table.insert(found[group], entry)
            end
        end
    end
    for _, list in ipairs(found) do
        table.sort(list, function(a, b)
            if a.name ~= b.name then
                return a.name < b.name
            end
            return a.id < b.id
        end)
    end
end

-- Deleting ------------------------------------------------------------------------

local function Say(text)
    if window and window.statusLine then
        window.statusLine:SetText(text or "")
    end
end

-- Whether `entry` still belongs to group `group` (the bags, the log or the
-- professions may have changed since the list was drawn).
local function StillIn(entry, group)
    local hub = Hub()
    return hub ~= nil and not Kept()[entry.id] and not ForCrafts(CraftItems(hub), entry.id)
        and Classify(hub, entry.id) == group
end

-- Picks up a stack of `entry` from its slot, checked at each step (see the
-- header). True when the cursor now holds that item; else it says why,
-- leaves the cursor empty and returns false.
local function PickUp(entry)
    local pickup = C_Container and C_Container.PickupContainerItem or PickupContainerItem
    if not (pickup and GetCursorInfo and ClearCursor and DeleteCursorItem) then
        Say(L["The game does not let this addon pick items up: nothing deleted."])
        return false
    end
    local okCursor, holding = Call(GetCursorInfo)
    local okTarget, targeting = true, false
    if SpellIsTargeting then
        okTarget, targeting = Call(SpellIsTargeting)
    end
    if not okCursor or holding ~= nil or not okTarget or targeting then
        Say(L["Your cursor is holding something: put it down first. Nothing deleted."])
        return false
    end
    local bag, slot = entry.bag, entry.slot
    if ItemAt(bag, slot) ~= entry.id then
        bag, slot = Find(entry.id)
    end
    if not bag then
        Say(L["%s is no longer in your bags."]:format(entry.name))
        Refresh()
        return false
    end
    local info = SlotInfo(bag, slot)
    if not info or info.locked then
        Say(L["%s is busy: try again in a moment. Nothing deleted."]:format(entry.name))
        return false
    end
    Call(pickup, bag, slot)
    local ok, kind, id = Call(GetCursorInfo)
    if not (ok and kind == "item" and id == entry.id) then
        Call(ClearCursor)
        Say(L["%s could not be picked up: nothing deleted."]:format(entry.name))
        return false
    end
    return true
end

-- Group 1: deletes a stack of `entry` at once.
local function DeleteNow(entry)
    if not StillIn(entry, 1) then
        Say(L["%s is no longer a leftover: the list is drawn again."]:format(entry.name))
        Refresh()
        return
    end
    if PickUp(entry) then
        DeleteCursorItem()
        Say(L["Deleted %s."]:format(entry.name))
    end
end

-- The dialog for an item of `quality` and game class `classID`, as the
-- game picks it (header).
local function DialogFor(quality, classID)
    local quest = classID == CLASS_QUEST
    if type(quality) == "number" and quality >= QUALITY_RARE and quality ~= QUALITY_HEIRLOOM then
        return quest and "DELETE_GOOD_QUEST_ITEM" or "DELETE_GOOD_ITEM"
    end
    return quest and "DELETE_QUEST_ITEM" or "DELETE_ITEM"
end

-- This module's dialog, for a client without the game's: its Yes deletes
-- only while the cursor still holds the item (`data.id`).
local function OwnDialog()
    StaticPopupDialogs[OWN_DIALOG] = StaticPopupDialogs[OWN_DIALOG] or {
        text = L["Delete %s? This cannot be undone."],
        button1 = L["Delete"], button2 = L["Cancel"],
        OnAccept = function(_, data)
            local ok, kind, id = Call(GetCursorInfo)
            if ok and kind == "item" and type(data) == "table" and id == data.id then
                DeleteCursorItem()
            else
                Call(ClearCursor)
            end
        end,
        OnCancel = function() Call(ClearCursor) end,
        timeout = 0, whileDead = true, hideOnEscape = true, showAlert = true,
        preferredIndex = 3, -- (as the kit's: the game's own dialogs keep the first ones untainted)
    }
    return OWN_DIALOG
end

-- Groups 2 and 4: picks a stack of `entry` up and asks the game's
-- confirmation, whose Yes deletes it.
local function DeleteAsked(entry, group)
    if not StillIn(entry, group) then
        Say(L["%s has changed: the list is drawn again."]:format(entry.name))
        Refresh()
        return
    end
    if not (type(StaticPopupDialogs) == "table" and StaticPopup_Show) then
        Say(L["The game's confirmation cannot be shown: nothing deleted."])
        return
    end
    if not PickUp(entry) then
        return
    end
    local which = DialogFor(entry.quality, entry.classID)
    local data
    if not StaticPopupDialogs[which] then
        which, data = OwnDialog(), { id = entry.id }
    end
    local ok, dialog = Call(StaticPopup_Show, which, entry.name, nil, data)
    if not (ok and dialog) then
        Call(ClearCursor)
        Say(L["The game's confirmation cannot be shown: nothing deleted."])
        return
    end
    Say(L["Confirm in the game's dialog to delete %s."]:format(entry.name))
end

local function Keep(entry)
    Kept()[entry.id] = true
    Say(L["%s is kept: forget kept items on this module's page."]:format(entry.name))
    Refresh()
    if ns.Redraw then
        ns.Redraw()
    end
end

-- The window ----------------------------------------------------------------------

local GROUPS = {
    { title = L["Leftovers"], note = L["Quest items with no auction price: every quest that uses them is done, "
        .. "none can be repeated, and no quest gives them. Deleted at once, no question asked."] },
    { title = L["Doubtful"], note = L["A quest that uses them is not done (abandoned or never taken: the game "
        .. "does not say which) or can be repeated, a quest gives them, or they may be ordinary items that can be "
        .. "sold or used. Check before deleting: the game asks first."] },
    { title = L["Starts a quest"], note = L["They begin a quest you have not done. Use one to read the quest."] },
    { title = L["No known use"], note = L["Quest, key and odd items that no quest uses, with no use, vendor price "
        .. "or auction price known. Only known uses are ruled out: the game asks first."] },
}

-- `copper` with the game's coin icons, the coins at 0 left out (as
-- Undercut.lua's).
local function Money(copper)
    local parts = {}
    for _, coin in ipairs({ { math.floor(copper / 10000), GOLD }, { math.floor(copper / 100) % 100, SILVER },
            { copper % 100, COPPER } }) do
        if coin[1] > 0 then
            parts[#parts + 1] = coin[1] .. coin[2]
        end
    end
    return #parts > 0 and table.concat(parts, " ") or "0" .. COPPER
end

local function TipLine(text, color, wrap)
    GameTooltip:AddLine(text, color[1], color[2], color[3], wrap)
end

-- A row's tooltip (header): the game's own for the item's bag slot, looked
-- for again when stale, else for its link, else its name; then this
-- module's lines, read in the refresh. SetBagItem is on the game's
-- GameTooltip itself (/tibo check, 2026-12-09); not tested in game here.
local function ShowItemTip(row)
    local entry = row.entry
    if not entry then
        return
    end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    local bag, slot = entry.bag, entry.slot
    if ItemAt(bag, slot) ~= entry.id then
        bag, slot = Find(entry.id)
    end
    local shown = bag ~= nil and Call(GameTooltip.SetBagItem, GameTooltip, bag, slot)
    if not shown then
        shown = Call(GameTooltip.SetHyperlink, GameTooltip, "item:" .. entry.id)
    end
    if not shown then
        TipLine(entry.name, Kit.C_GOLD)
    end
    TipLine(" ", Kit.C_TEXT)
    TipLine(entry.why, Kit.C_GOLD, true)
    local parts = { { L["Quests that use it:"], entry.quests }, { L["Quests that give it:"], entry.rewards } }
    for _, part in ipairs(parts) do
        if part[2][1] then
            TipLine(part[1], Kit.C_MUTED)
            for _, line in ipairs(part[2]) do
                TipLine(line, Kit.C_TEXT, true)
            end
        end
    end
    TipLine(L["Vendor price: %s"]:format(entry.sell and Money(entry.sell) or L["not known"]), Kit.C_TEXT)
    TipLine(L["Auction price: %s"]:format(entry.auction and Money(entry.auction) or L["not known"]), Kit.C_TEXT)
    TipLine(L["In your bags: %d"]:format(entry.count), Kit.C_TEXT)
    GameTooltip:Show()
end

-- A row of card `card`: the icon with the count, the name and the reasons
-- (cut to a line each), Keep, and Delete (none in group 3); its tooltip,
-- ShowItemTip's. Its entry is row.entry.
local function Row(card, group)
    local row = CreateFrame("Frame", nil, card)
    row:SetSize(column - 16, ROW_H)
    row:EnableMouse(true)
    row:SetScript("OnEnter", ShowItemTip)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ICON, ICON)
    row.icon:SetPoint("LEFT", 6, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if group ~= 3 then
        row.delete = Kit.FlatButton(row, 64, L["Delete"], function()
            if group == 1 then
                DeleteNow(row.entry)
            else
                DeleteAsked(row.entry, group)
            end
        end, "danger")
        Kit.SetLabel(row.delete, L["Delete"], 64)
        row.delete:SetPoint("RIGHT", -4, 0)
        row.delete.tipTitle = L["Delete"]
        row.delete.tipText = group == 1 and L["Deletes one stack of it now. It cannot be undone."]
            or L["Picks one stack of it up and asks the game's confirmation to delete it."]
    end
    row.keep = Kit.FlatButton(row, 56, L["Keep"], function() Keep(row.entry) end)
    Kit.SetLabel(row.keep, L["Keep"], 56)
    if row.delete then
        row.keep:SetPoint("RIGHT", row.delete, "LEFT", -6, 0)
    else
        row.keep:SetPoint("RIGHT", -4, 0)
    end
    row.keep.tipTitle = L["Keep"]
    row.keep.tipText = L["Hides this item from the list from now on, on this character. Forget kept items on "
        .. "this module's page."]
    -- The count in the icon's corner, as the bags show it (Disenchant.lua's).
    row.count = Kit.Text(row, "GameFontHighlightSmall", Kit.C_WHITE, 12, true)
    row.count:SetPoint("BOTTOMRIGHT", row.icon, "BOTTOMRIGHT", 2, -1)
    row.name = Kit.Text(row, "GameFontHighlight", Kit.C_TEXT)
    row.reason = Kit.Text(row, "GameFontHighlightSmall", Kit.C_MUTED)
    -- (both ends at the same height: the right end against Keep's top, which
    -- sits (ROW_H - 24) / 2 down)
    local keepTop = -(ROW_H - 24) / 2
    for index, text in ipairs({ row.name, row.reason }) do
        local top = index == 1 and -3 or -19
        text:SetPoint("TOPLEFT", 6 + ICON + 8, top)
        text:SetPoint("TOPRIGHT", row.keep, "TOPLEFT", -8, top - keepTop)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
    end
    return row
end

local function Fill(row, entry)
    row.entry = entry
    row.icon:SetTexture(entry.icon)
    row.name:SetText(entry.name)
    row.count:SetText(entry.count > 1 and tostring(entry.count) or "")
    row.reason:SetText(table.concat(entry.reasons, "; "))
end

-- Draws `found` in the cards, or the line that says what is missing.
local function Draw(missing)
    drawn, drawnMissing = true, missing
    local content = window.scroll.content
    window.missing:SetShown(missing ~= nil)
    window.missing:SetText(missing or "")
    local y, any = 0, false
    for group, card in ipairs(window.cards) do
        local list = missing == nil and found[group] or {}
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
        y = 40
    end
    content:SetHeight(y)
    window.scroll:Fit(y)
end

-- Sorts the bags again and draws them; only while the window shows.
function Refresh()
    if not (window and window:IsShown()) then
        return
    end
    local hub, missing = Hub()
    if hub then
        Scan(hub)
    else
        found = { {}, {}, {}, {} }
    end
    Draw(missing)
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
    window.missing:SetWidth(column - 12)
    window.empty:SetWidth(column - 12)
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
    window = Kit.Shell("TiboQoLQuestItemsFrame", { width = WIDTH, height = HEIGHT, title = module.title,
        icon = ns.ICON, status = true, resize = { minWidth = MIN_WIDTH, minHeight = MIN_HEIGHT, maxWidth = MAX_SIZE,
            maxHeight = MAX_SIZE, onResize = function(_, width, height) Layout(width, height) end } })
    local scroll = Kit.Scroll(window, 48)
    scroll:SetPoint("TOPLEFT", PAD, -TOP)
    window.scroll = scroll
    local content = scroll.content
    for _, name in ipairs({ "missing", "empty" }) do
        local text = Kit.Text(content, "GameFontHighlight", name == "missing" and Kit.C_EMPTY or Kit.C_MUTED)
        text:SetPoint("TOPLEFT", 6, -8)
        text:SetJustifyH("LEFT")
        window[name] = text
    end
    window.empty:SetText(L["Nothing to clean up: no item in your bags is left from an old quest."])
    window.cards = {}
    for group, info in ipairs(GROUPS) do
        local card = Kit.Card(content, column, 100, info.title)
        card.note = Kit.Text(card, "GameFontHighlightSmall", Kit.C_MUTED)
        card.note:SetPoint("TOPLEFT", 14, -NOTE_Y)
        card.note:SetJustifyH("LEFT")
        card.note:SetText(info.note)
        card.rows = {}
        if group == 1 then
            card.next = Kit.FlatButton(card, 100, L["Delete next"], function()
                if found[1][1] then
                    DeleteNow(found[1][1])
                end
            end, "danger")
            Kit.SetLabel(card.next, L["Delete next"], 100)
            card.next:SetPoint("TOPRIGHT", -8, -6)
            card.next.tipTitle = L["Delete next"]
            card.next.tipText = L["Deletes the first item of this list, one stack per click. It cannot be undone."]
            card.title:SetPoint("TOPRIGHT", card.next, "TOPLEFT", -8, -6) -- (the title's 12 down, less the button's 6)
            card.title:SetJustifyH("LEFT")
            card.title:SetWordWrap(false)
        end
        card:Hide()
        window.cards[group] = card
    end
    Layout(window:GetWidth(), window:GetHeight()) -- (the size saved, if any, is the window's already)
    events = CreateFrame("Frame")
    events:SetScript("OnEvent", function() Refresh() end)
    window:SetScript("OnHide", function()
        Unregister()
        Say("")
    end)
    module.window = window
end

-- Opens the window and keeps it up to date while it shows (no refresh while
-- hidden: QuestUses' first call walks every quest).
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
    if window then
        window:Hide()
    end
end

function module.Rows()
    return {
        { L["Quest leftovers"], L["Opens the window that lists what old quests left in your bags. Also /tibo qol "
            .. "items."],
            function() return active and L["Open"] or L["Off"] end,
            function() Open() end, action = true },
        { L["Items kept"], L["The items you chose to keep are hidden from the window on this character. A click "
            .. "forgets them all, so they are listed again."],
            function()
                local count = KeptCount()
                return count > 0 and L["Forget %d"]:format(count) or L["None"]
            end,
            function()
                ns.Character().questItemsKeep = nil
                Refresh()
            end, action = true },
    }
end

ns.AddModule(module)
