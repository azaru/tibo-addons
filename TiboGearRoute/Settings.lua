local _, ns = ...

-- The settings panel, docked beside the window: every setting (Core.DEFAULTS)
-- in folding sections, one open at a time. A setting that hangs from another
-- shows only while that one is on. Each has a tooltip saying what it does; a
-- change works the route out again (Display's only redraws the list).
--   Addons     the addons it reads, and what is lost without each
--   Specs      which spec lines the route is for
--   Quests     quest rewards, by kind of quest
--   Dungeons   dungeon loot, and which dungeons count
--   Crafting   crafted gear, and who makes it
--   Vendors    vendor gear, by kind of vendor
--   Swapping   how eagerly to swap, how far to plan, the best quality
--   Slots      which slots the route covers
--   Display    what the list's lines show
-- "Reset to defaults" (the footer) puts every setting back; vetoes stay.
-- Its texts are in the player's language (ns.L, Locale.lua).

local Settings = {}
ns.Settings = Settings

local Core, W, View, L = ns.Core, ns.W, ns.View, ns.L
local Kit = TiboKit
local C_EMPTY = Kit.C_EMPTY

local WIDTH, PAD = 300, 12
local INNER = WIDTH - 2 * PAD - 10 -- the sections' width (the scroll bar takes 10)
local HEAD = 28

local panel
local sections = {}
local section -- the one being built

local function Apply(displayOnly)
    Settings.Update()
    if displayOnly then ns.UI.Update() else ns.UI.UpdateSettings() Core.Refresh() end
end

---------------------------------------------------------------- building blocks

local function Section(key, title)
    local box = Kit.Card(panel.scroll.content, INNER, HEAD)
    local head = CreateFrame("Button", nil, box)
    head:SetPoint("TOPLEFT")
    head:SetPoint("TOPRIGHT")
    head:SetHeight(HEAD)
    if box.look then
        -- A classic card (`look`): no band, an open section is ruled off
        -- below as a card's title is, and the light stays inside the border
        -- (5 in, as the kit's own rows).
        local light = W.Highlight(head)
        light:ClearAllPoints()
        light:SetPoint("TOPLEFT", 5, -5)
        light:SetPoint("BOTTOMRIGHT", -5, 5)
    else
        local band = W.Fill(head, "BACKGROUND", Kit.C_WHITE, 0.05)
        band:SetAllPoints()
        W.Highlight(head)
    end
    local text = W.Text(head, "body")
    text:SetPoint("LEFT", 8, 0)
    local sign = W.Text(head, "header")
    sign:SetPoint("RIGHT", -10, 0)
    sign:SetTextColor(Kit.C_MUTED[1], Kit.C_MUTED[2], Kit.C_MUTED[3])
    local body = CreateFrame("Frame", nil, box)
    body:SetPoint("TOPLEFT", 0, -HEAD)
    body:SetPoint("TOPRIGHT", 0, -HEAD)
    if box.look then
        Kit.Divider(body:CreateTexture(nil, "ARTWORK"), "TOP", 8, 0) -- (shown with the body)
    end
    section = { key = key, box = box, body = body, sign = sign, text = text, title = title, controls = {} }
    W.On(head, "OnClick", function()
        ns.db.settingsOpen = ns.db.settingsOpen ~= key and key or ""
        Settings.Update()
    end)
    sections[#sections + 1] = section
end

-- Adds control `frame` to the section being built. opts: indent (levels),
-- needs (a function: the control shows only while it is true), height (a
-- number, or a function for one that changes).
local function Add(frame, opts)
    opts = opts or {}
    section.controls[#section.controls + 1] = { frame = frame, indent = (opts.indent or 0) * 12, needs = opts.needs,
        height = opts.height or 20 }
    return frame
end

local function Width(opts)
    return INNER - 12 - ((opts and opts.indent or 0) * 12)
end

-- A switch. opts: get/set (a plain setting `key` otherwise), display (the
-- setting only changes how the list looks), label (a function, for a label
-- that changes), and Add's.
local function Switch(key, label, tip, opts)
    opts = opts or {}
    local get = opts.get or function() return ns.db[key] end
    local set = opts.set or function(on) ns.db[key] = on end
    local row = W.Switch(section.body, Width(opts), label, get, function(on)
        set(on)
        Apply(opts.display)
    end)
    W.Tip(row, label, tip)
    if opts.label then
        local Update = row.Update
        function row:Update()
            row.label:SetText(opts.label() or "")
            W.Tip(row, opts.label(), tip)
            Update(row)
        end
    end
    return Add(row, opts)
end

-- A number setting `key`. `format`: its line with the value (`zero`: the
-- line at 0, if another).
local function Stepper(key, format, zero, tip, low, high, step, opts)
    local row = W.Stepper(section.body, Width(opts), function(value)
        return ((value == 0 and zero) or format):format(value)
    end, function() return ns.db[key] end, function(value)
        ns.db[key] = value
        Apply(opts and opts.display)
    end, low, high, step)
    local Update = row.Update
    function row:Update()
        Update(row)
        W.Tip(row, row.label:GetText(), tip, L["Shift-click - or +: five steps at a time."])
    end
    return Add(row, opts)
end

-- A number setting `key` that moves along `values` (ascending) instead of
-- by a fixed step. text(value) gives its line.
local function Scale(key, values, text, tip, opts)
    local function At()
        for i, v in ipairs(values) do
            if v >= ns.db[key] then return i end
        end
        return #values
    end
    local row = W.Stepper(section.body, Width(opts), function(i) return text(values[i]) end, At, function(i)
        ns.db[key] = values[i]
        Apply()
    end, 1, #values, 1)
    local Update = row.Update
    function row:Update()
        Update(row)
        W.Tip(row, row.label:GetText(), tip, L["Shift-click - or +: five steps at a time."])
    end
    return Add(row, opts)
end

-- A line of grey text (wrapped). `text` may be a function.
local function Note(text, opts)
    opts = opts or {}
    local holder = CreateFrame("Frame", nil, section.body)
    holder:SetSize(Width(opts), 14)
    local fs = W.Text(holder, "small")
    fs:SetPoint("TOPLEFT", 4, 0)
    fs:SetWidth(Width(opts) - 8)
    fs:SetWordWrap(true)
    function holder:Update()
        fs:SetText(type(text) == "function" and text() or text)
    end
    opts.height = function() return math.max(12, fs:GetStringHeight() or 12) + 4 end
    return Add(holder, opts)
end

-- A pick-one setting `key`: its question, then a line per choice.
-- choices: { { value, label }, ... }.
local function Choice(key, question, tip, choices, opts)
    opts = opts or {}
    Note(question, { indent = opts.indent, needs = opts.needs })
    for _, choice in ipairs(choices) do
        local row = W.Radio(section.body, Width(opts), choice[2],
            function() return ns.db[key] == choice[1] end,
            function()
                ns.db[key] = choice[1]
                Apply(opts.display)
            end)
        W.Tip(row, choice[2], choice[3] or tip)
        Add(row, { indent = opts.indent, needs = opts.needs })
    end
end

-- A line of small buttons: { { label, tip, run }, ... }.
local function Buttons(list, opts)
    local holder = CreateFrame("Frame", nil, section.body)
    holder:SetSize(Width(opts), 20)
    local x = 4
    for _, item in ipairs(list) do
        local b = W.Button(holder, item[1], nil, 18, function()
            item[3]()
            Apply()
        end)
        b:SetPoint("LEFT", x, 0)
        x = x + b:GetWidth() + 4
        W.Tip(b, item[1], item[2])
    end
    function holder:Update() end
    return Add(holder, opts)
end

---------------------------------------------------------------- the sections

local function On(key) return function() return ns.db[key] end end

local function Build()
    Section("addons", function()
        local missing = 0
        for _, a in ipairs(ns.Sources.Addons()) do
            if a.missing then missing = missing + 1 end
        end
        return missing == 0 and L["Addons"] or L["Addons  %s%d missing|r"]:format(W.Hex(C_EMPTY), missing)
    end)
    Note(L["The addons the route is read from. It needs the first, and uses whichever of the others are there."])
    for i = 1, #ns.Sources.Addons() do
        Note(function()
            local a = ns.Sources.Addons()[i]
            local ok = a.state == "ok"
            local name = W.Hex(ok and Kit.C_BOUND or a.missing and C_EMPTY or Kit.C_MUTED) .. a.name .. "|r"
            if not ok then
                return L["%s %s.\nIt gives %s: without it %s."]:format(name, ns.Sources.STATE[a.state], a.gives, a.without)
            end
            return L["%s %s%s.\nGives %s."]:format(name, ns.Sources.STATE[a.state], a.version and (" (" .. a.version .. ")") or "",
                a.gives)
        end)
    end

    Section("specs", L["Specs"])
    Note(L["The route is for one spec, by its own scores. With several at once, each spec switched on gets its own route in the same list: an item they share shows once, the others say which spec they are for."])
    Switch("multiSpec", L["Several specs at once"], L["Off: switching a spec on switches the other off. On: every spec switched on gets its own route, by its own scores and with its own weapons; a quest's reward is planned for one of them only, unless they want the same item."],
        { needs = function() return #Core.Lines() > 1 end })
    for i = 1, 6 do
        local function Line() return Core.Lines()[i] end
        Switch(nil, L["Spec"], L["A spec line set up in Forever Leveling BiS: its main spec or one of its off specs."], {
            needs = function() return Line() ~= nil end,
            label = function() local line = Line() return line and line.label end,
            get = function() local line = Line() return line and line.on end,
            set = function(on) local line = Line() if line then Core.SelectLine(line.key, on) end end })
    end
    Note(L["Add off specs in Forever Leveling BiS's settings to plan for them too, instead or as well."],
        { needs = function() return #Core.Lines() < 2 end })

    Section("owned", L["Bags and bank"])
    Switch("owned", L["Gear you already have"], L["Gear in your bags or bank that beats what you wear is planned first: a step says where it is. Each copy is scored as it is, its random suffix included, and it stands in for the same item from any other source."])
    local owned = { indent = 1, needs = On("owned") }
    Switch("ownedBags", L["Bags"], L["What is in your bags now."], owned)
    Switch("ownedBank", L["Bank"], L["What was in your bank the last time you had it open: the game only tells while it is. Open it to bring this up to date."], owned)

    Section("quests", L["Quests"])
    Switch("quests", L["Quest rewards"], L["Gear given by quests you haven't done, open to your faction, race and class. One reward is planned per quest."])
    local quest = { indent = 1, needs = On("quests") }
    Switch("worldQuests", L["Open world quests"], L["Quests done outside dungeons. Off: only dungeon quests count."], quest)
    Switch("dungeonQuests", L["Dungeon quests"], L["Quests done inside a dungeon, as Dungeon Journal lists them. Off: only quests of the open world count."], quest)
    Switch("questClass", L["Class quests"], L["Quests only your class can do."], quest)
    Switch("questProfession", L["Profession quests"], L["Quests that ask for a profession: counted when this character has it at the skill asked (as SkillUp Forever knows it). Off: never."], quest)
    Switch("questRepeatable", L["Repeatable quests"], L["Quests you can hand in again and again, usually for tokens or materials."], quest)
    Switch("questRaid", L["Raid quests"], L["Quests marked as raid quests."], quest)
    Choice("questRep", L["Quests that ask for reputation:"], nil, {
        { "never", L["Never"], L["Quests only open at some standing with a faction are left out."] },
        { "have", L["When I have the reputation"], L["Only those whose standing this character has reached."] },
        { "always", L["Always"], L["All of them; those you can't do yet say \"needs reputation\"."] },
    }, quest)
    Stepper("questBelow", L["From %d levels under the quest's"], L["From the quest's own level"],
        L["How early a quest counts as doable: this many levels under its own level, and never before the level it asks for."], 0, 10, 1, quest)

    Section("dungeons", L["Dungeons"])
    Note(L["%sDungeon Journal isn't installed or enabled:|r without that addon there is no dungeon loot, no dungeon quests and no list of dungeons."]:format(W.Hex(C_EMPTY)),
        { needs = function() return not ns.Sources.Has("journal") end })
    Switch("dungeons", L["Dungeon loot"], L["Gear dropped in dungeons, as Dungeon Journal lists it. A drop is never certain: these steps may take several runs."])
    local loot = { indent = 1, needs = On("dungeons") }
    Switch("trash", L["Trash drops"], L["Loot of a dungeon's ordinary enemies, not its bosses: rarer and less certain still."], loot)
    Stepper("dungeonBelow", L["From %d levels under the boss's"], L["From the boss's own level"],
        L["How early a boss's loot counts: this many levels under the boss's level, and never before the dungeon's lowest level."], 0, 10, 1, loot)
    local dungeons = ns.Sources.DungeonList()
    if dungeons[1] then
        local live = function() return ns.db.dungeons or (ns.db.quests and ns.db.dungeonQuests) end
        Note(L["Dungeons that count, for their loot and their quests:"], { needs = live })
        Buttons({
            { L["All"], L["Count every dungeon."], function() ns.db.dungeonsOff = {} end },
            { L["None"], L["Leave every dungeon out: then switch on the ones you run."], function()
                for _, d in ipairs(dungeons) do ns.db.dungeonsOff[d.name] = true end
            end },
        }, { needs = live })
        for _, d in ipairs(dungeons) do
            Switch(nil, ("%s  %s%s|r"):format(d.name, W.Hex(Kit.C_MUTED), d.level), L["Whether this dungeon's loot and quests count."], {
                needs = live,
                get = function() return not ns.db.dungeonsOff[d.name] end,
                set = function(on) ns.db.dungeonsOff[d.name] = not on or nil end })
        end
    end

    Section("crafting", L["Crafting"])
    Note(L["%sSkillUp Forever isn't installed or enabled:|r without that addon there is no crafted gear, and profession quests don't count."]:format(W.Hex(C_EMPTY)),
        { needs = function() return not ns.Sources.Has("skillup") end })
    Switch("crafting", L["Crafted gear"], L["Gear made with professions, as SkillUp Forever lists it."])
    local craft = { indent = 1, needs = On("crafting") }
    Choice("craftBy", L["Made by:"], nil, {
        { "known", L["Recipes my characters know"], L["Only what one of your characters can make today."] },
        { "mine", L["My professions, at any skill"], L["Anything this character's professions can ever make."] },
        { "anyone", L["Anyone"], L["Every recipe: to buy, or to have made."] },
    }, craft)
    local known = { indent = 2, needs = function() return ns.db.crafting and ns.db.craftBy == "known" end }
    Switch("craftLearnable", L["and recipes they can learn"], L["Also recipes none of your characters knows yet, when one has the skill to learn it. Each character's skill is noted when you play it."], known)
    local learnable = { indent = 2, needs = function() return ns.db.crafting and ns.db.craftBy == "known" and ns.db.craftLearnable end }
    Stepper("craftSkillAhead", L["or are %d skill points short of"], L["at the skill they have now"],
        L["Recipes to learn count too when a character is this many skill points short of them: gear you could make after a little skilling up."], 0, 75, 5,
        learnable)
    Switch("craftObtainable", L["only patterns you can get now"], L["A recipe to learn counts only when a trainer teaches it, a vendor of your faction sells its pattern, or Auctionator's scans saw the pattern (as recently as the Auction house settings ask, at any price). Patterns that only drop or come from quests are left out. Vendors are only known with a recent SkillUp Forever."], learnable)

    Section("vendors", L["Vendors"])
    Switch("vendors", L["Vendor gear"], L["Gear sold by vendors friendly to your faction. A step names the vendor, its title and its zone."])
    local vendor = { indent = 1, needs = On("vendors") }
    Switch("vendorOrdinary", L["Ordinary merchants"], L["Common gear anyone buys for money: armor and weapon merchants."], vendor)
    Switch("vendorLimited", L["Merchants' better stock"], L["Uncommon or better gear sold for money that doesn't bind when picked up. Much of it is limited stock: the vendor may be sold out."], vendor)
    Switch("vendorReputation", L["Reputation vendors"], L["Gear that binds when bought and isn't PvP gear: faction quartermasters, as a rule. The data doesn't say which standing each item asks."], vendor)
    Switch("vendorBattleground", L["Battleground vendors"], L["The battleground factions' supply officers: gear for reputation with that battleground's faction."], vendor)
    Switch("vendorPvP", L["PvP rank vendors"], L["The officers of the PvP halls: gear that asks for a PvP rank."], vendor)

    Section("auction", L["Auction house"])
    Note(L["What Auctionator's scans last saw for sale. It is as fresh as your last scan there, not live: an item may be gone, or dearer."])
    Note(L["%sAuctionator isn't installed or enabled:|r there are no prices to read."]:format(W.Hex(C_EMPTY)),
        { needs = function() return not ns.Sources.Has("auctionator") end })
    Note(L["%sThis version of Auctionator keeps its prices another way:|r items with a random suffix (\"of the Bear\") can't be told apart, and count as the plain item, without the suffix's stats."]:format(W.Hex(C_EMPTY)),
        { needs = function() local a = Core.auction return a and a.suffixes and a.suffixes.unreadable or false end })
    Switch("auction", L["Auction house gear"], L["Gear seen for sale at the auction house counts as a source, from the level the item asks for. It also brings in items no quest, dungeon, recipe or vendor gives (world drops). When an item has another source at the same level, that one shows."])
    local auction = { indent = 1, needs = On("auction") }
    Switch("auctionLastScan", L["Only my last scan"], L["Only what was for sale the day of your last scan (Auctionator keeps sightings by day, so an earlier scan the same day counts too). Scan right before planning and this is as close to live as it gets."], auction)
    Stepper("auctionMaxAge", L["Seen in the last %d days"], L["Seen today"], L["How old a sighting still counts. Lower: closer to what is really for sale, if you scan often."], 0, 21, 1,
        { indent = 2, needs = function() return ns.db.auction and not ns.db.auctionLastScan end })
    Scale("auctionMaxPrice", { 0, 0.1, 0.25, 0.5, 1, 2, 3, 5, 7.5, 10, 15, 20, 30, 40, 50, 75, 100, 150, 200, 300, 500, 750, 1000, 2000, 5000 },
        function(gold)
            if gold == 0 then return L["At any price"] end
            return gold < 1 and L["Up to %d silver"]:format(gold * 100 + 0.5) or L["Up to %s gold"]:format(gold)
        end, L["Items whose lowest price was above this are left out."], auction)
    Scale("auctionPerLevel", { 0, 0.05, 0.1, 0.15, 0.25, 0.5, 0.75, 1, 1.5, 2, 3, 5, 10 },
        function(gold)
            if gold == 0 then return L["No cap per level"] end
            return gold < 1 and L["Up to %d silver per level"]:format(gold * 100 + 0.5) or L["Up to %s gold per level"]:format(gold)
        end, L["A cap that grows with the item: this much for each level the item asks for. At 1 gold per level, a level 41 helmet counts up to 41 gold and a level 58 one up to 58. Both caps apply."], auction)
    Switch("auctionOnlyAlone", L["Only what nothing else gives"], L["The auction house only for items no quest, dungeon, recipe or vendor gives, whatever the other settings: world drops, mostly."], auction)
    Stepper("auctionMinLast", L["Bought gear lasts %d levels"], L["Bought gear lasts as any other"], L["An item to buy is skipped when a better one would replace it within this many levels. It counts when higher than Swapping's own."], 0, 20, 1, auction)
    Switch("auctionHint", L["Show auction prices"], L["A step from a quest, a dungeon, a recipe or a vendor says in its tooltip what the item cost at the auction house, if it was seen there in the last three weeks."], { display = true })

    Section("swapping", L["Swapping"])
    Note(L["Keep an item until the best one you can get scores this much more:"])
    Stepper("tolerance", L["Armor: +%d%%"], L["Armor: any gain"], L["For armor pieces and cloaks. Higher: fewer swaps, further from the best."], 0, 100, 5)
    Stepper("jewelryTolerance", L["Jewelry: +%d%%"], L["Jewelry: any gain"], L["For necks, rings and trinkets."], 0, 100, 5)
    Stepper("weaponTolerance", L["Weapons: +%d%%"], L["Weapons: any gain"], L["For weapons, shields and off-hand items, where a swap usually matters more."], 0, 100, 5)
    Stepper("minGain", L["Ignore gains under %d points"], L["No minimum gain"],
        L["Whatever the percentages, a swap worth fewer score points than this is left out. It stops slots with tiny scores (trinkets) from filling the route."], 0, 20, 1)
    Stepper("minLast", L["Skip items replaced within %d levels"], L["Take items however briefly they last"],
        L["An item that a clearly better one would replace this soon is skipped: you keep what you wear and wait for the better one. Empty slots take what there is."], 0, 20, 1)
    Stepper("ahead", L["Plan %d levels ahead"], nil,
        L["How far the route goes, up to the level cap. Steps past your current stat-weight range are marked * (scored with today's weights)."], 1, 60, 1)
    Choice("maxQuality", L["Best quality planned:"], L["Items above this quality are left out, whatever their source."], {
        { 4, L["Up to epic"] }, { 3, L["Up to rare"] }, { 2, L["Up to uncommon"] },
    })
    Switch("classArmor", L["Heaviest armor type only"], L["Once your class can wear a heavier armor type (mail to plate, leather to mail, at level 40), lighter armor is no longer planned from that level on."])

    Section("slots", L["Slots"])
    Buttons({
        { L["All"], L["Plan every slot."], function() ns.db.slotsOff = {} end },
        { L["None"], L["Plan no slot: then switch on the ones you want."], function()
            for _, key in ipairs(View.SLOT_ORDER) do ns.db.slotsOff[key] = true end
        end },
    })
    for _, key in ipairs(View.SLOT_ORDER) do
        Switch(nil, View.SLOT_NAME[key], L["Whether the route plans this slot."], {
            get = function() return not ns.db.slotsOff[key] end,
            set = function(on) ns.db.slotsOff[key] = not on or nil end })
    end

    Section("display", L["Display"])
    Switch("minimap", L["Minimap button"], L["The button on the minimap's edge that opens this window. /tgr opens it too."], {
        get = function() return ns.db.minimap end,
        set = function(on) ns.db.minimap = on ns.Minimap.Update() end, display = true })
    Switch("showScores", L["Show scores"], L["Each step's score beside its gain, as Forever Leveling BiS scores it."], { display = true })
    Note(L["How the steps are grouped, and which levels show, is picked in the window's Group by line."])
end

---------------------------------------------------------------- the panel

local function Create()
    local frame = ns.UI.Frame()
    -- (the kit's side panel: the window's surface and header, docked beside
    -- it and counted when the window is fitted to the screen)
    panel = Kit.SidePanel(frame, WIDTH, L["Route settings"], W.ICON, Kit.HEADER, W.Safe(function() Settings.Hide() end))
    panel.scroll = Kit.Scroll(panel, 60)
    panel.scroll:SetPoint("TOPLEFT", PAD, -(Kit.HEADER + 10))
    panel.scroll:SetPoint("BOTTOMRIGHT", -(PAD + 10), 40)
    panel.scroll.content:SetWidth(INNER)
    local defaults = W.Button(panel, L["Reset to defaults"], nil, 22, function()
        Core.Defaults()
        Apply()
        ns.UI.Update()
    end)
    defaults:SetPoint("BOTTOMLEFT", PAD, 9)
    W.Tip(defaults, L["Reset to defaults"], L["Puts every setting back to its default, the specs included."], L["Vetoed items and saved scores stay."])
    Build()
end

-- Redraws every control from its setting and lays the sections out again.
function Settings.Update()
    if not (panel and panel:IsShown()) then return end
    local y = 0
    for _, s in ipairs(sections) do
        local open = ns.db.settingsOpen == s.key
        s.sign:SetText(open and "-" or "+")
        s.text:SetText(type(s.title) == "function" and s.title() or s.title)
        local c = open and Kit.C_GOLD or Kit.C_TEXT
        s.text:SetTextColor(c[1], c[2], c[3])
        s.box:ClearAllPoints()
        s.box:SetPoint("TOPLEFT", 0, -y)
        local height = HEAD
        s.body:SetShown(open)
        if open then
            local at = 8
            for _, c in ipairs(s.controls) do
                local shown = not c.needs or c.needs()
                c.frame:SetShown(shown and true or false)
                if shown then
                    c.frame:Update()
                    c.frame:ClearAllPoints()
                    c.frame:SetPoint("TOPLEFT", 6 + c.indent, -at)
                    at = at + (type(c.height) == "function" and c.height() or c.height) + 2
                end
            end
            s.body:SetHeight(at + 6)
            height = height + at + 6
        end
        s.box:SetHeight(height)
        y = y + height + 8
    end
    panel.scroll:Fit(y)
end

function Settings.Show()
    if not ns.UI.Frame() then return end
    if not panel then Create() end
    panel:Dock() -- (on the window's right, or its left with no room there)
    panel:Show()
    ns.db.panelOpen = true -- (open again next time)
    ns.UI.Frame().settings:SetActive(true)
    Settings.Update()
end

-- Closes the panel (its close button).
function Settings.Hide()
    if panel and panel:IsShown() then Settings.Toggle() end
end

function Settings.Toggle()
    if panel and panel:IsShown() then
        panel:Hide()
        ns.db.panelOpen = false
        ns.UI.Frame().settings:SetActive(false)
    else
        Settings.Show()
    end
end
