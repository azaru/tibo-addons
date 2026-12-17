local addonName, ns = ...

-- The window (/tgr, /tibogearroute), in TiboKit's look (Widgets.lua).
--   header       the level range; Filters (folds the bar away), Vetoed,
--                Settings
--   filter bar   every filter, without labels: the kinds of source, each
--                with its own options in a pop-up, the specs (they change
--                the route), how the list is grouped and which levels show
--                (the list only), More's line, Reset (see "filter bar")
--   list         the steps under folding headers. A step:
--                  [icon] Item name                   +13.4 (+18%)
--                         Legs · Quest: Name          until level 38
--                (a step bought or crafted at a price, with "Show gold per
--                point": "1g 20s/point · until level 38" at the right)
--                Hover: the item's tooltip, what it replaces, the source.
--                Shift-click links it. The cross at its right vetoes it:
--                a vetoed item is never planned again.
--                With the auction's "Show what the caps leave out", a
--                "Left out by price" group after Now: the upgrades a price
--                cap leaves out now, each with its cost per point. With
--                Swapping's "Show skipped upgrades", a "Skipped for a better
--                one" group after that: what the levels rule skips now, each
--                with the level the better one comes at.
--   Vetoed       the vetoed items instead of the route, to accept them again
--   footer       the state: working, loading (the list may change), complete;
--                on its right Buy (while the auction addon can make lists:
--                see "shopping list"), Undo veto, and the kit's red notice
--                while addons are missing (Settings' Addons section says
--                which)
-- The route is worked out again while the window is open when gear, level,
-- spec, quests or the price addon's prices change.
-- /tgr debug | reset | refresh | shot (a screenshot of the window, for
-- checking how it looks).
-- Where the window opens is TiboKit's to keep (TiboKitDB); an ns.db.window
-- of this addon's is handed to it the first time the window is made.
-- Its texts are in the player's language (ns.L, Locale.lua); /tgr debug's
-- lines stay English, for bug reports.
-- License: GPL-3.0-or-later.

local UI = {}
ns.UI = UI

local Core, W, View, L = ns.Core, ns.W, ns.View, ns.L
local Kit = TiboKit
local C_GOLD, C_MUTED, C_BOUND, C_EMPTY, C_WHITE = Kit.C_GOLD, Kit.C_MUTED, Kit.C_BOUND, Kit.C_EMPTY, Kit.C_WHITE

-- (the kit's header is 22 pixels taller than the old title band: the window
-- grows by as much, so that the list keeps its height)
local WIDTH, HEIGHT, PAD = 580, 642, 12
local ROW, HEADER = 38, 24
local LIST_WIDTH = WIDTH - 2 * PAD - 10

local frame
local rows, headers = {}, {}
local mode = "route" -- or "veto": the vetoed items
local undo           -- the item vetoed last, while it can be undone

local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local Icon = (C_Item and C_Item.GetItemIconByID) or GetItemIcon

---------------------------------------------------------------- texts

-- Item `id`'s name in its quality colour, and its quality (nil: not loaded).
-- With random suffix `suffix` (a bonus ID), its name with it.
local function ItemName(id, suffix)
    local name, _, quality = Info(id)
    name = suffix and Info(ns.Sources.ItemString(id, suffix)) or name
        or ns.Catalog.Name(id) or L["item %d"]:format(id)
    local c = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if c and c.hex then return c.hex .. name .. "|r", quality end
    return name, quality
end

-- A veto key (Core.Veto's) as its item ID and its random suffix, if any.
local function KeyParts(key)
    if type(key) == "number" then return key end
    local id, suffix = key:match("^(%d+):(%d+)$")
    return tonumber(id), tonumber(suffix)
end

local function RingColour(quality)
    local c = quality and quality >= 2 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if c then return c.r, c.g, c.b, 0.85 end
    if quality == 1 then return 0.6, 0.6, 0.6, 1 end
    if quality == 0 then return 0.38, 0.38, 0.38, 1 end
    return Kit.C_EDGE_STRONG[1], Kit.C_EDGE_STRONG[2], Kit.C_EDGE_STRONG[3], 1
end

local VENDOR_KIND = { ordinary = L["Vendor"], limited = L["Vendor (limited stock?)"],
    reputation = L["Reputation vendor"], battleground = L["Battleground vendor"], pvp = L["PvP rank vendor"] }

-- A source as text: its kind in the kind's colour, then where (`short`:
-- without the dungeon's name, under that dungeon's header).
local Money = W.Money

-- "12g, seen today": what the price addon last saw of an item.
local function AuctionText(price, age)
    if age == 0 then return L["%s, seen today"]:format(Money(price)) end
    if age == 1 then return L["%s, seen yesterday"]:format(Money(price)) end
    return L["%s, seen %d days ago"]:format(Money(price), age)
end

local function SourceText(s, short)
    local kind, where
    if s.type == "quest" then
        kind, where = L["Quest"], tostring(s.name or s.quest)
        if s.dungeon and not short then where = where .. " (" .. s.dungeon .. ")" end
        if s.reputation then where = where .. W.Hex(C_EMPTY) .. " " .. L["needs reputation"] .. "|r" end
    elseif s.type == "vendor" then
        kind = VENDOR_KIND[s.kind] or L["Vendor"]
        where = (s.name or "?") .. (s.title and s.title ~= "" and (" <%s>"):format(s.title) or "")
            .. (s.zone and (", " .. s.zone) or "")
    elseif s.type == "auction" then
        kind, where = L["Auction house"], AuctionText(s.price, s.age)
    elseif s.type == "owned" then
        kind, where = s.where == "bank" and L["In your bank"] or L["In your bags"], L["equip it"]
    elseif s.type == "craft" then
        local Name = (C_Spell and C_Spell.GetSpellName) or GetSpellInfo
        kind = L["Craft"]
        -- (s.by: a character key, "Name-realm")
        where = s.by and s.by:match("^[^-]+") or s.profession or (Name and Name(s.recipe)) or L["recipe %d"]:format(s.recipe)
        if s.learn then
            where = L["%s, once the recipe is learned (skill %d)"]:format(where, s.skill)
        elseif s.skill and not s.by then
            where = L["%s (skill %d)"]:format(where, s.skill)
        end
        -- (its materials' cost at the auction house, when every one was priced)
        if s.price then where = L["%s, materials %s"]:format(where, Money(s.price)) end
    else
        -- (Dungeon Journal's English name for a dungeon's ordinary enemies, as a boss)
        local boss = s.boss == ns.DungeonSource.TRASH and L["Trash Drops"] or s.boss
        kind, where = short and L["Drop"] or L["Dungeon"], short and (boss or "?") or ("%s, %s"):format(s.dungeon or "?", boss or "?")
    end
    return ("%s%s|r %s"):format(W.Hex(W.SOURCE[s.type] or C_MUTED), kind, where)
end

local function Lasts(step)
    return step.untilLevel and L["until level %d"]:format(step.untilLevel) or L["to the end"]
end

-- "+6.1 (+8%)": the score a step (or one spec's part of it) adds, and its
-- share of what it replaces (of both hands, for a hand: Route.Build), as
-- Forever Leveling BiS's tooltip says it; "+6.1" alone into an empty slot.
local function Gain(step)
    local gain, base = step.gain or (step.score - step.prevScore), step.base or step.prevScore
    local text = ("%+.1f"):format(gain)
    if base > 0 then
        local pct = gain / base * 100
        text = text .. (" (%+d%%)"):format(pct < 0 and math.ceil(pct - 0.5) or math.floor(pct + 0.5))
    end
    return text
end

-- "1g 20s per point" (`short`: "1g 20s/point"): what each score point a
-- step with a price (bought, or a craft's materials) adds costs; nil when it
-- costs nothing.
local function PerPoint(step, short)
    local price, gain = step.source.price, step.gain or (step.score - step.prevScore)
    if not price or gain <= 0 then return nil end
    return (short and L["%s/point"] or L["%s per point"]):format(Money(math.floor(price / gain + 0.5)))
end

-- The specs a step is for, with several planned at once: "All specs" or
-- their names; nil with one spec.
local function SpecTag(step)
    if not step.specs then return end
    if step.all then return L["All specs"] end
    local names = {}
    for i, own in ipairs(step.specs) do names[i] = own.label end
    return table.concat(names, " + ")
end

-- What can't be read, and what that costs: a paragraph per addon that isn't there.
local function MissingText()
    local parts = {}
    for _, a in ipairs(ns.Sources.Addons()) do
        if a.missing then
            parts[#parts + 1] = L["%s %s.\nIt gives %s: without it %s."]:format(W.Hex(C_EMPTY) .. a.name .. "|r",
                ns.Sources.STATE[a.state], a.gives, a.without)
        end
    end
    return table.concat(parts, "\n\n")
end

local function MissingCount()
    local n = 0
    for _, a in ipairs(ns.Sources.Addons()) do
        if a.missing then n = n + 1 end
    end
    return n
end

---------------------------------------------------------------- actions

-- (key: Core.Veto's, an item ID or "<item ID>:<suffix>")
local function Veto(key)
    Core.Veto(key, true)
    undo = key
    Core.Refresh()
    UI.Update()
end

local function Accept(id)
    Core.Veto(id, false)
    if undo == id then undo = nil end
    Core.Refresh()
    UI.Update()
end

---------------------------------------------------------------- list lines

-- A line of the game tooltip in colour `c` (TiboKit's palette).
local function TipLine(text, c, wrap)
    GameTooltip:AddLine(text, c[1], c[2], c[3], wrap)
end

local function Row(i)
    if rows[i] then return rows[i] end
    local row = CreateFrame("Button", nil, frame.list.content)
    row:SetSize(LIST_WIDTH, ROW - 2)
    local card = W.Fill(row, "BACKGROUND", Kit.C_PANEL)
    card:SetAllPoints()
    W.Highlight(row)
    row.ring = row:CreateTexture(nil, "BORDER")
    row.ring:SetSize(30, 30)
    row.ring:SetPoint("LEFT", 8, 0)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(28, 28)
    row.icon:SetPoint("CENTER", row.ring, "CENTER")
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.name = W.Text(row, "body")
    row.name:SetPoint("TOPLEFT", 46, -5)
    row.gain = W.Text(row, "body")
    row.gain:SetPoint("TOPRIGHT", -40, -5)
    row.gain:SetJustifyH("RIGHT")
    row.name:SetPoint("TOPRIGHT", row.gain, "TOPLEFT", -12, 0) -- (cut before the gain, however wide)
    row.sub = W.Text(row, "small")
    row.sub:SetPoint("BOTTOMLEFT", 46, 5)
    row.chip = W.Fill(row, "BORDER", C_BOUND, 0.14)
    row.chip:SetPoint("RIGHT", row.gain, "RIGHT", 5, 0)
    row.lasts = W.Text(row, "small")
    row.lasts:SetPoint("BOTTOMRIGHT", -40, 5)
    row.lasts:SetJustifyH("RIGHT")
    row.sub:SetPoint("BOTTOMRIGHT", row.lasts, "BOTTOMLEFT", -8, 0) -- (cut before how long it lasts)
    -- the veto cross (the route) or the Accept button (the vetoed items)
    row.veto = CreateFrame("Button", nil, row)
    row.veto:SetSize(22, 22)
    row.veto:SetPoint("RIGHT", -8, 0)
    local Colour = W.Cross(row.veto, 10)
    Colour(C_MUTED, 0.5)
    W.Tip(row.veto, L["Veto this item"], L["It is never planned again, from any source, and the route is worked out without it. An auction house item with a random suffix (\"of the Bear\") is vetoed with that suffix only. Vetoed (in the title bar) lists the vetoed items, to accept them again."])
    W.On(row.veto, "OnEnter", function(self)
        Colour(C_EMPTY)
        Kit.ShowTip(self)
    end)
    W.On(row.veto, "OnLeave", function(self)
        Colour(C_MUTED, 0.5)
        Kit.HideTip(self)
    end)
    W.On(row.veto, "OnClick", function() Veto(row.key) end)
    row.accept = W.Button(row, L["Accept"], 60, 20, function() Accept(row.key) end)
    row.accept:SetPoint("RIGHT", -8, 0)
    W.Tip(row.accept, L["Accept this item again"], L["It can be planned again."])
    W.On(row, "OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(self.suffix and ns.Sources.ItemString(self.id, self.suffix) or "item:" .. self.id)
        local step = self.step
        GameTooltip:AddLine(" ")
        if step then
            if step.missed then
                TipLine(L["TiboGearRoute: left out by your price caps"], C_EMPTY)
            elseif step.skipped then
                TipLine(L["TiboGearRoute: skipped, %s comes at level %d"]:format(
                    (ItemName(step.betterId, step.betterSuffix)), step.betterLevel), C_MUTED, true)
            else
                TipLine(step.level <= Core.result.level and L["TiboGearRoute: now, kept %s"]:format(Lasts(step))
                    or L["TiboGearRoute: at level %d, kept %s"]:format(step.level, Lasts(step)), C_GOLD)
            end
            TipLine(SourceText(step.source), C_WHITE, true)
            if PerPoint(step) then TipLine(PerPoint(step), C_WHITE, true) end
            TipLine(step.prevId and L["Replaces %s"]:format((ItemName(step.prevId))) or L["Fills an empty slot"], C_WHITE, true)
            -- (what it costs at the auction house, when that isn't its source already)
            local price, age
            if ns.db.auctionHint and step.source.type ~= "auction" and step.source.type ~= "owned" then
                price, age = ns.Sources.Auction(step.id)
            end
            if price then
                -- (an item with random suffixes: its price by ID is its cheapest suffix's)
                local text = ns.Sources.AuctionVariants(step.id) and L["%sAlso at the auction house|r for %s (its cheapest suffix)"]
                    or L["%sAlso at the auction house|r for %s"]
                TipLine(text:format(W.Hex(W.SOURCE.auction), AuctionText(price, age)), C_WHITE, true)
            end
            -- (several specs by their mean: what it brings each of them)
            for _, own in ipairs(step.perSpec or {}) do
                TipLine(L["%s: %s"]:format(own.label, Gain(own)), C_MUTED, true)
            end
            -- (several specs at once: what it is for each spec that plans it)
            for _, own in ipairs(step.specs or {}) do
                TipLine(own.betterLevel and L["%s: %s, a better one at level %d"]:format(own.label, Gain(own), own.betterLevel)
                    or own.prevId and L["%s: %s at level %d, kept %s, replaces %s"]:format(own.label, Gain(own), own.level,
                    Lasts(own), (ItemName(own.prevId)))
                    or L["%s: %s at level %d, kept %s, replaces nothing"]:format(own.label, Gain(own), own.level, Lasts(own)),
                    C_MUTED, true)
            end
            TipLine(L["Shift-click: link in chat. The cross vetoes it (never planned again)."], C_MUTED, true)
        else
            TipLine(L["Vetoed: never planned."], C_EMPTY)
            TipLine(L["Accept puts it back."], C_MUTED, true)
        end
        GameTooltip:Show()
    end)
    W.On(row, "OnLeave", function() GameTooltip:Hide() end)
    W.On(row, "OnClick", function(self)
        local _, link = Info(self.suffix and ns.Sources.ItemString(self.id, self.suffix) or self.id)
        if link and IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(link) end
    end)
    rows[i] = row
    return row
end

local function Header(i)
    if headers[i] then return headers[i] end
    local h = CreateFrame("Button", nil, frame.list.content)
    h:SetSize(LIST_WIDTH, HEADER - 2)
    W.Highlight(h)
    h.bar = W.Fill(h, "ARTWORK", C_GOLD)
    h.bar:SetSize(3, 14)
    h.bar:SetPoint("LEFT", 2, 0)
    h.title = W.Text(h, "header")
    h.title:SetPoint("LEFT", 12, 0)
    h.count = W.Text(h, "small")
    h.count:SetPoint("LEFT", h.title, "RIGHT", 8, 0)
    h.sign = W.Text(h, "header")
    h.sign:SetPoint("RIGHT", -10, 0)
    h.sign:SetTextColor(C_MUTED[1], C_MUTED[2], C_MUTED[3])
    W.On(h, "OnClick", function(self)
        if not self.key then return end
        ns.db.folded[self.key] = not ns.db.folded[self.key] or nil
        UI.Update()
    end)
    headers[i] = h
    return h
end

-- Fills the list from `lines`: { header = true, ... }, { step = ... } or
-- { vetoed = item ID }.
local function Draw(lines)
    local nRows, nHeaders, y = 0, 0, 0
    local result = Core.result
    for _, line in ipairs(lines) do
        if line.header then
            nHeaders = nHeaders + 1
            local h = Header(nHeaders)
            if y > 0 then y = y + 8 end
            h:SetPoint("TOPLEFT", 0, -y)
            y = y + HEADER
            h.key = line.key
            Kit.Color(h.bar, line.muted and C_MUTED or line.source and W.SOURCE[line.source] or C_GOLD)
            h.title:SetText(line.title)
            h.count:SetText((line.note and (L["levels %s"]:format(line.note) .. "  ·  ") or "")
                .. (line.count == 1 and L["1 item"] or L["%d items"]:format(line.count)))
            h.sign:SetText(line.key and (line.folded and "+" or "-") or "")
            h:Show()
        else
            nRows = nRows + 1
            local row = Row(nRows)
            row:SetPoint("TOPLEFT", 0, -y)
            y = y + ROW
            local step = line.step
            -- (a vetoed line: its key, an item or one random suffix of it)
            local id, suffix = step and step.id, step and step.suffix
            if not step then id, suffix = KeyParts(line.vetoed) end
            row.id, row.suffix, row.step = id, suffix, step
            row.key = suffix and (id .. ":" .. suffix) or id
            local name, quality = ItemName(id, suffix)
            row.icon:SetTexture(Icon(id))
            row.ring:SetColorTexture(RingColour(quality))
            row.name:SetText(name)
            row.veto:SetShown(step ~= nil)
            row.accept:SetShown(step == nil)
            if step then
                local parts = {}
                local tag = SpecTag(step)
                if tag then parts[1] = W.Hex(step.all and C_MUTED or C_GOLD) .. tag .. "|r" end
                if ns.db.view ~= "level" then
                    parts[#parts + 1] = step.level <= result.level and L["Now"] or L["Level %d"]:format(step.level)
                end
                if ns.db.view ~= "slot" then parts[#parts + 1] = View.SLOT_NAME[step.group] or step.group end
                parts[#parts + 1] = SourceText(step.source, ns.db.view == "dungeon")
                row.sub:SetText(table.concat(parts, "  ·  "))
                local gain = Gain(step)
                if ns.db.showScores then gain = ("%s  %s%.1f|r"):format(gain, W.Hex(C_MUTED), step.score) end
                row.gain:SetText(W.Hex(C_BOUND) .. gain .. "|r")
                row.chip:SetSize(row.gain:GetStringWidth() + 10, 16)
                row.chip:Show()
                -- (the cost per point beside how long it lasts, which the line on its left is cut before)
                local lasts = (step.skipped and L["a better one at level %d"]:format(step.betterLevel) or Lasts(step))
                    .. (step.level > result.weightsTo and " *" or "")
                local perPoint = (ns.db.showPerPoint or step.missed) and PerPoint(step, true)
                row.lasts:SetText(perPoint and (perPoint .. "  ·  " .. lasts) or lasts)
            else
                row.sub:SetText(L["Vetoed: never planned"])
                row.gain:SetText("")
                row.chip:Hide()
                row.lasts:SetText("")
            end
            row:Show()
        end
    end
    for i = nRows + 1, #rows do rows[i]:Hide() end
    for i = nHeaders + 1, #headers do headers[i]:Hide() end
    frame.list:Fit(y)
end

---------------------------------------------------------------- filter bar

-- The bar holds every filter, its lines without labels, top to bottom:
--   the kinds of source: a chip each, on or off, whose chevron opens that
--     kind's own options (OPTIONS) in a pop-up, the chevron marked while one
--     of them isn't its default and grey while none applies
--   the specs, when Forever Leveling BiS has more than one spec line
--   how the list is grouped and which levels show; at its right end More
--     (the kit's Kit.MoreButton), how many of its line's filters aren't
--     their default after its name, and Reset, only while a filter isn't
--   More's line (ns.db.advancedOpen): the slots (in a pop-up), the best
--     quality, the heaviest armor type
-- A line longer than the bar wraps, its right-hand controls staying on its
-- first row. The header's Filters button (the kit's Kit.FiltersButton) folds
-- the bar away (ns.db.filtersFolded), and has a dot while a filter isn't its
-- default.
local LINE, GAP, INSET, TOP = 26, 4, 8, 4
local BAR_WIDTH = WIDTH - 2 * PAD

-- Each kind of source: the setting its chip switches, and the settings its
-- chevron's pop-up holds.
local KINDS = {
    { kind = "quest", key = "quests", own = { "worldQuests", "dungeonQuests", "questClass", "questProfession",
        "questRepeatable", "questRaid", "questRep", "questBelow" } },
    { kind = "dungeon", key = "dungeons", own = { "trash", "dungeonBelow", "dungeonsOff" } },
    { kind = "craft", key = "crafting", own = { "craftBy", "craftLearnable", "craftSkillAhead", "craftObtainable" } },
    { kind = "vendor", key = "vendors", own = { "vendorOrdinary", "vendorLimited", "vendorReputation",
        "vendorBattleground", "vendorPvP" } },
    { kind = "auction", key = "auction", own = { "auctionLastScan", "auctionMaxAge", "auctionMaxPrice",
        "auctionPerLevel", "auctionPerPoint", "auctionPerUse", "auctionMissed", "auctionOnlyAlone", "auctionMinLast" } },
    { kind = "owned", key = "owned", own = { "ownedBags", "ownedBank" } },
}
local MORE = { "slotsOff", "maxQuality", "classArmor" }

-- The bar's filters: what its Reset puts back. Not how the list is grouped
-- (view), nor the specs: who the route is for, not a filter.
UI.FILTERS = { "range" }
for _, k in ipairs(KINDS) do
    UI.FILTERS[#UI.FILTERS + 1] = k.key
    for _, key in ipairs(k.own) do UI.FILTERS[#UI.FILTERS + 1] = key end
end
for _, key in ipairs(MORE) do UI.FILTERS[#UI.FILTERS + 1] = key end
for _, key in ipairs(UI.FILTERS) do Core.OWN[key] = true end -- (a character may keep its own: Core.lua)

local function Differs(keys)
    for _, key in ipairs(keys) do
        if Core.Differs(key) then return true end
    end
    return false
end

-- How many of `keys` aren't their default.
local function Changed(keys)
    local count = 0
    for _, key in ipairs(keys) do
        if Core.Differs(key) then count = count + 1 end
    end
    return count
end

local function Rerun()
    UI.UpdateSettings()
    Core.Refresh()
end

-- The addons each kind of source is read from.
local function Has(key) return ns.Sources.Has(key) end
local SOURCE_NEEDS = {
    quest = { text = L["QuestieDB (or Dungeon Journal, for dungeon quests)"],
        has = function() return Has("questie") or Has("journal") end },
    dungeon = { text = "Dungeon Journal", has = function() return Has("journal") end },
    craft = { text = "SkillUp Forever", has = function() return Has("skillup") end },
    vendor = { text = "QuestieDB", has = function() return Has("questie") end },
    auction = { text = "Auctionator", has = function() return Has("auctionator") end },
    owned = { text = L["nothing"], has = function() return true end },
}

-- Each chip's tooltip: its title, what it plans, and a hint (the chevron's
-- otherwise).
local TIPS = {
    quest = { L["Quest rewards"], L["Gear given by quests you haven't done, open to your faction, race and class. One reward is planned per quest."] },
    dungeon = { L["Dungeon loot"], L["Gear dropped in dungeons, as Dungeon Journal lists it. A drop is never certain: these steps may take several runs."],
        L["The arrow at its right: this kind's own options."] .. " " .. L["Dungeon quests are under Quests."] },
    craft = { L["Crafted gear"], L["Gear made with professions, as SkillUp Forever lists it."] },
    vendor = { L["Vendor gear"], L["Gear sold by vendors friendly to your faction. A step names the vendor, its title and its zone."] },
    auction = { L["Auction house gear"], L["Gear seen for sale at the auction house counts as a source, from the level the item asks for. It also brings in items no quest, dungeon, recipe or vendor gives (world drops). When an item has another source at the same level, that one shows, unless it is a craft whose materials cost more here. The price caps apply to crafts too, by what their materials cost."]
        .. "\n\n" .. L["What Auctionator's scans last saw for sale. It is as fresh as your last scan there, not live: an item may be gone, or dearer."] },
    owned = { L["Gear you already have"], L["Gear in your bags or bank that beats what you wear is planned first: a step says where it is. Each copy is scored as it is, its random suffix included, and it stands in for the same item from any other source."] },
}

local function On(key) return function() return ns.db[key] end end

-- What each pop-up holds, built once on `F` (a W.Form): a kind of source's
-- own options, or More's slots. A row shows while it applies (`needs`).
local OPTIONS = {}

function OPTIONS.quest(F)
    local quest = { needs = On("quests") }
    F:Tick("worldQuests", L["Open world quests"], L["Quests done outside dungeons. Off: only dungeon quests count."], quest)
    F:Tick("dungeonQuests", L["Dungeon quests"], L["Quests done inside a dungeon, as Dungeon Journal lists them. Off: only quests of the open world count."], quest)
    F:Tick("questClass", L["Class quests"], L["Quests only your class can do."], quest)
    F:Tick("questProfession", L["Profession quests"], L["Quests that ask for a profession: counted when this character has it at the skill asked (as SkillUp Forever knows it). Off: never."], quest)
    F:Tick("questRepeatable", L["Repeatable quests"], L["Quests you can hand in again and again, usually for tokens or materials."], quest)
    F:Tick("questRaid", L["Raid quests"], L["Quests marked as raid quests."], quest)
    F:Choice("questRep", L["Quests that ask for reputation:"], nil, {
        { "never", L["Never"], L["Quests only open at some standing with a faction are left out."] },
        { "have", L["When I have the reputation"], L["Only those whose standing this character has reached."] },
        { "always", L["Always"], L["All of them; those you can't do yet say \"needs reputation\"."] },
    }, quest)
    F:Stepper("questBelow", L["From %d levels under the quest's"], L["From the quest's own level"],
        L["How early a quest counts as doable: this many levels under its own level, and never before the level it asks for."], 0, 10, 1, quest)
end

function OPTIONS.dungeon(F)
    local loot = { needs = On("dungeons") }
    F:Tick("trash", L["Trash drops"], L["Loot of a dungeon's ordinary enemies, not its bosses: rarer and less certain still."], loot)
    F:Stepper("dungeonBelow", L["From %d levels under the boss's"], L["From the boss's own level"],
        L["How early a boss's loot counts: this many levels under the boss's level, and never before the dungeon's lowest level."], 0, 10, 1, loot)
    local dungeons = ns.Sources.DungeonList()
    if not dungeons[1] then return end
    -- (the list counts for dungeon quests too, with the loot left out)
    local live = function() return ns.db.dungeons or (ns.db.quests and ns.db.dungeonQuests) end
    F:Note(L["Dungeons that count, for their loot and their quests:"], { needs = live })
    F:Buttons({
        { L["All"], L["Count every dungeon."], function() ns.db.dungeonsOff = {} end },
        { L["None"], L["Leave every dungeon out: then tick the ones you run."], function()
            for _, d in ipairs(dungeons) do ns.db.dungeonsOff[d.name] = true end
        end },
    }, { needs = live })
    local items = {}
    for i, d in ipairs(dungeons) do
        items[i] = { ("%s  %s%s|r"):format(d.name, W.Hex(Kit.C_MUTED), d.level),
            function() return not ns.db.dungeonsOff[d.name] end,
            function(on) ns.db.dungeonsOff[d.name] = not on or nil end }
    end
    F:Ticks("dungeonsOff", items, 2, L["Whether this dungeon's loot and quests count."], { needs = live })
end

function OPTIONS.craft(F)
    local craft = { needs = On("crafting") }
    F:Choice("craftBy", L["Made by:"], nil, {
        { "known", L["Recipes my characters know"], L["Only what one of your characters can make today."] },
        { "mine", L["My professions, at any skill"], L["Anything this character's professions can ever make."] },
        { "anyone", L["Anyone"], L["Every recipe: to buy, or to have made."] },
    }, craft)
    local known = { indent = 1, needs = function() return ns.db.crafting and ns.db.craftBy == "known" end }
    F:Tick("craftLearnable", L["and recipes they can learn"], L["Also recipes none of your characters knows yet, when one has the skill to learn it. Each character's skill is noted when you play it."], known)
    local learnable = { indent = 2, needs = function() return ns.db.crafting and ns.db.craftBy == "known" and ns.db.craftLearnable end }
    F:Stepper("craftSkillAhead", L["or are %d skill points short of"], L["at the skill they have now"],
        L["Recipes to learn count too when a character is this many skill points short of them: gear you could make after a little skilling up."], 0, 75, 5,
        learnable)
    F:Tick("craftObtainable", L["only patterns you can get now"], L["A recipe to learn counts only when a trainer teaches it, a vendor of your faction sells its pattern, or Auctionator's scans saw the pattern (as recently as the Auction chip's options ask, at any price). Patterns that only drop or come from quests are left out. Vendors are only known with a recent SkillUp Forever."], learnable)
end

function OPTIONS.vendor(F)
    local vendor = { needs = On("vendors") }
    F:Tick("vendorOrdinary", L["Ordinary merchants"], L["Common gear anyone buys for money: armor and weapon merchants."], vendor)
    F:Tick("vendorLimited", L["Merchants' better stock"], L["Uncommon or better gear sold for money that doesn't bind when picked up. Much of it is limited stock: the vendor may be sold out."], vendor)
    F:Tick("vendorReputation", L["Reputation vendors"], L["Gear that binds when bought and isn't PvP gear: faction quartermasters, as a rule. The data doesn't say which standing each item asks."], vendor)
    F:Tick("vendorBattleground", L["Battleground vendors"], L["The battleground factions' supply officers: gear for reputation with that battleground's faction."], vendor)
    F:Tick("vendorPvP", L["PvP rank vendors"], L["The officers of the PvP halls: gear that asks for a PvP rank."], vendor)
end

-- The steps of the caps per level, per point and per level it lasts, in gold.
local SMALL_PRICES = { 0, 0.01, 0.02, 0.03, 0.04, 0.05, 0.06, 0.07, 0.08, 0.09, 0.1, 0.12, 0.15, 0.2, 0.25, 0.3, 0.35,
    0.4, 0.5, 0.6, 0.7, 0.75, 0.8, 0.9, 1, 1.25, 1.5, 1.75, 2, 2.5, 3, 4, 5, 6, 7, 8, 10 }

function OPTIONS.auction(F)
    local auction = { needs = On("auction") }
    F:Note(L["%sThis version of Auctionator keeps its prices another way:|r items with a random suffix (\"of the Bear\") can't be told apart, and count as the plain item, without the suffix's stats."]:format(W.Hex(C_EMPTY)),
        { needs = function()
            local a = Core.auction
            return ns.db.auction and a and a.suffixes and a.suffixes.unreadable or false
        end })
    F:Tick("auctionLastScan", L["Only my last scan"], L["Only what your last scan saw. After a full scan, exactly what it listed; after a quick scan, what was for sale that day (Auctionator keeps sightings by day, so an earlier scan the same day counts too). Scan right before planning and this is as close to live as it gets."], auction)
    F:Stepper("auctionMaxAge", L["Seen in the last %d days"], L["Seen today"], L["How old a sighting still counts. Lower: closer to what is really for sale, if you scan often."], 0, 21, 1,
        { indent = 1, needs = function() return ns.db.auction and not ns.db.auctionLastScan end })
    F:Price("auctionMaxPrice", L["Price cap"], L["At any price"],
        { 0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.75, 1, 1.5, 2, 2.5, 3, 4, 5, 6, 7, 8, 9, 10, 12, 15, 17.5, 20, 25, 30, 35, 40,
            45, 50, 60, 70, 80, 90, 100, 125, 150, 175, 200, 250, 300, 400, 500, 750, 1000, 1500, 2000, 3000, 5000 },
        L["Items whose lowest price was above this are left out, and crafts whose materials cost more."], auction)
    F:Price("auctionPerLevel", L["Cap per level"], L["No cap per level"],
        SMALL_PRICES,
        L["A cap that grows with the item: this much for each level the item asks for. At 1 gold per level, a level 41 helmet counts up to 41 gold and a level 58 one up to 58. Every cap applies."], auction)
    F:Price("auctionPerPoint", L["Cap per point"], L["No cap per point"],
        SMALL_PRICES,
        L["A cap by what an item brings: this much for each score point it adds over what it replaces. A big upgrade may cost more than a small one. Every cap applies."], auction)
    F:Price("auctionPerUse", L["Cap per level it lasts"], L["No cap per level it lasts"],
        SMALL_PRICES,
        L["A cap by how long an item is worn: this much for each level until a better one would replace it. At 1 gold per level, a helmet replaced 3 levels later counts up to 3 gold. An item nothing replaces counts until the last level planned, so at that level nothing priced passes. Every cap applies."], auction)
    F:Tick("auctionMissed", L["Show what the caps leave out"], L["Under Now, the upgrades you could buy or craft now that a price cap leaves out, with what each score point costs, so you can tell whether one is worth it anyway."],
        { needs = function()
            local db = ns.db
            return db.auction and (db.auctionMaxPrice > 0 or db.auctionPerLevel > 0 or db.auctionPerPoint > 0
                or db.auctionPerUse > 0)
        end })
    F:Tick("auctionOnlyAlone", L["Only what nothing else gives"], L["The auction house only for items no quest, dungeon, recipe or vendor gives, whatever the other filters: world drops, mostly."], auction)
    F:Stepper("auctionMinLast", L["Bought gear lasts %d levels"], L["Bought gear lasts as any other"], L["An item to buy, or to craft from priced materials, is skipped when a better one would replace it within this many levels. It counts when higher than the one in Settings, under Swapping."], 0, 20, 1, auction)
end

function OPTIONS.owned(F)
    local owned = { needs = On("owned") }
    F:Tick("ownedBags", L["Bags"], L["What is in your bags now."], owned)
    F:Tick("ownedBank", L["Bank"], L["What was in your bank the last time you had it open: the game only tells while it is. Open it to bring this up to date."], owned)
end

function OPTIONS.slots(F)
    F:Buttons({
        { L["All"], L["Plan every slot."], function() ns.db.slotsOff = {} end },
        { L["None"], L["Plan no slot: then tick the ones you want."], function()
            for _, key in ipairs(View.SLOT_ORDER) do ns.db.slotsOff[key] = true end
        end },
    })
    local items = {}
    for i, key in ipairs(View.SLOT_ORDER) do
        items[i] = { View.SLOT_NAME[key], function() return not ns.db.slotsOff[key] end,
            function(on) ns.db.slotsOff[key] = not on or nil end }
    end
    F:Ticks("slotsOff", items, 3, L["Whether the route plans this slot."])
end

-- How wide each pop-up is (the dungeons' and the slots' in columns).
local POPUP_WIDTH = { quest = 300, dungeon = 520, craft = 310, vendor = 280, auction = 310, owned = 220, slots = 400 }

local UpdateBar

-- `owner`'s pop-up (owner.popup), holding OPTIONS[name]: built hidden with
-- the bar, so that a filter's key is known before its pop-up first opens.
local function MakePopup(owner, name)
    local popup = W.Popup(frame, POPUP_WIDTH[name])
    popup.form = W.Form(popup.content, POPUP_WIDTH[name] - 18, Rerun)
    OPTIONS[name](popup.form)
    owner.popup = popup
end

-- Lays `owner`'s pop-up out from what applies now, under `owner`, from its
-- left edge, moved left to stay within the bar.
local function Anchor(owner)
    local popup = owner.popup
    popup:Fit(popup.form:Layout(6) + 4)
    local x = math.max(0, math.min(owner.barX or 0, BAR_WIDTH - popup:GetWidth()))
    return "TOPLEFT", frame.bar, "TOPLEFT", x, (owner.barY or 0) - 12
end

local function TogglePopup(owner)
    if owner.popup:IsShown() then
        owner.popup:Close()
    else
        owner.popup:Open(Anchor(owner))
    end
end

-- Lays line `row` of the bar out: `left` from its left edge, `right` from
-- its right end (the first rightmost); hidden controls take no room. A
-- control of `left` that would run into `right`, or past the bar's edge,
-- starts a new row. Returns how many rows the line took.
local function PlaceLine(bar, row, left, right)
    local function Put(control, x, r)
        local y = -(TOP + (r - 1) * LINE + 11)
        control:ClearAllPoints()
        control:SetPoint("LEFT", bar, "TOPLEFT", x, y)
        control.barX, control.barY = x, y
    end
    local x = BAR_WIDTH - INSET
    for _, control in ipairs(right or {}) do
        if control:IsShown() then
            x = x - control:GetWidth()
            Put(control, x, row)
            x = x - GAP
        end
    end
    local stop, cx, r = x - GAP, INSET, row
    for _, control in ipairs(left) do
        if control:IsShown() then
            local w = control:GetWidth()
            if cx > INSET and cx + w > (r == row and stop or BAR_WIDTH - INSET) then
                r, cx = r + 1, INSET
            end
            Put(control, cx, r)
            cx = cx + w + GAP
        end
    end
    return r - row + 1
end

local function CreateBar()
    local bar = Kit.Card(frame, BAR_WIDTH, 60)
    bar:SetPoint("TOPLEFT", PAD, -(Kit.HEADER + 9))
    bar:SetPoint("TOPRIGHT", -PAD, -(Kit.HEADER + 9))
    frame.bar = bar
    bar.sources = {}
    for i, k in ipairs(KINDS) do
        local chip = W.Chip(bar, View.SOURCE_NAME[k.kind], W.SOURCE[k.kind],
            function() return ns.db[k.key] end,
            function(on) ns.db[k.key] = on Rerun() end)
        W.WithChevron(chip, 10, function() TogglePopup(chip) end)
        chip.kind, chip.own, chip.needs = k.kind, k.own, SOURCE_NEEDS[k.kind]
        MakePopup(chip, k.kind)
        bar.sources[i] = chip
    end
    bar.specs = {}
    bar.multi = W.Chip(bar, L["Several"], nil,
        function() return ns.db.multiSpec end,
        function(on) ns.db.multiSpec = on Rerun() end)
    W.Tip(bar.multi, L["Several specs at once"], L["Off: the route is for one spec, the one you pick. On: pick several; the choice beside it says whether each gets its own route or they share one."])
    bar.mix = W.Segmented(bar, { { "each", L["Each its own"] }, { "average", L["Average"] } },
        function() return ns.db.specMix end,
        function(value) ns.db.specMix = value Rerun() end)
    bar.mix:Tip(L["Several specs: how"], L["Each its own: every spec lit gets its own route in the same list. Average: one route for all of them, armor and jewelry by the mean of their scores, so that one set of gear does for every spec; the weapons stay each spec's own. A step's tooltip says what it brings each spec."])
    bar.view = W.Segmented(bar, { { "level", L["Level"] }, { "slot", L["Slot"] }, { "source", L["Source"] },
        { "dungeon", L["Dungeon"] } },
        function() return ns.db.view end,
        function(value) ns.db.view = value UI.Update() end)
    bar.view:Tip(L["Group by"], L["How the list is grouped: by level, slot, kind of source or dungeon."])
    bar.range = W.Segmented(bar, { { "all", L["All levels"] }, { "now", L["Now"] }, { "soon", L["Next 5"] } },
        function() return ns.db.range end,
        function(value) ns.db.range = value UI.Update() end)
    bar.range:Tip(L["Levels shown"], L["Which steps the list shows: all of them, those for your level now, or those of the next five levels. The route stays the same."])
    bar.more = Kit.MoreButton(bar, L["More"], W.Safe(function()
        ns.db.advancedOpen = not ns.db.advancedOpen
        UpdateBar()
    end))
    bar.more:SetHeight(20)
    W.Tip(bar.more, L["More filters"], L["A line with the slots the route plans, the best quality and the heaviest armor type. The number after its name: how many of them aren't their default."])
    bar.reset = W.Button(bar, L["Reset"], nil, 20, function()
        W.ClosePopup()
        Core.Defaults(UI.FILTERS)
        Rerun()
    end)
    W.Tip(bar.reset, L["Reset filters"], L["Puts every filter of this bar back to its default: the kinds of source and their own options, which levels show, and More's line."],
        L["How the list is grouped, the specs and the settings stay."])

    -- More's line
    bar.slots = W.Button(bar, L["Slots"], nil, 20, function() TogglePopup(bar.slots) end)
    W.WithChevron(bar.slots, 14, function() TogglePopup(bar.slots) end)
    W.Tip(bar.slots, L["Slots"], L["Which slots the route plans."])
    W.Tip(bar.slots.chevron, L["Slots"], L["Which slots the route plans."])
    MakePopup(bar.slots, "slots")
    bar.quality = W.Segmented(bar, { { 4, L["Up to epic"] }, { 3, L["Up to rare"] }, { 2, L["Up to uncommon"] } },
        function() return ns.db.maxQuality end,
        function(value) ns.db.maxQuality = value Rerun() end)
    bar.quality:Tip(L["Best quality planned"], L["Items above this quality are left out, whatever their source."])
    bar.armor = W.Chip(bar, L["Heaviest armor type only"], nil,
        function() return ns.db.classArmor end,
        function(on) ns.db.classArmor = on Rerun() end)
    W.Tip(bar.armor, L["Heaviest armor type only"], L["Once your class can wear a heavier armor type (mail to plate, leather to mail, at level 40), lighter armor is no longer planned from that level on."])
end

function UpdateBar()
    local bar = frame.bar
    local lines = Core.Lines()
    local changed, folded = Changed(UI.FILTERS), ns.db.filtersFolded and true or false
    frame.filters:SetOpen(not folded, changed)
    W.Tip(frame.filters, L["Filters"], L["Shows or hides the filters above the list. A blue dot: one of them isn't its default."],
        #lines < 2 and L["Add off specs in Forever Leveling BiS's settings to plan for them too, instead or as well."] or nil)
    bar:SetShown(not folded)
    frame.list:ClearAllPoints()
    if folded then
        W.ClosePopup()
        frame.list:SetPoint("TOPLEFT", PAD, -(Kit.HEADER + 9))
    else
        frame.list:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -8)
    end
    frame.list:SetPoint("BOTTOMRIGHT", -(PAD + 10), 34)
    if folded then return end

    for _, chip in ipairs(bar.sources) do
        chip:Update()
        local has = chip.needs.has()
        chip:SetAlpha(has and 1 or 0.35) -- (its addon is missing)
        local tip = TIPS[chip.kind]
        if has then
            W.Tip(chip, tip[1], tip[2], tip[3] or L["The arrow at its right: this kind's own options."])
        else
            W.Tip(chip, tip[1], L["%sNothing to plan from here:|r it needs %s, which isn't installed or enabled."]:format(W.Hex(C_EMPTY), chip.needs.text),
                L["Settings' Addons section says what each addon gives."])
        end
        local applies = chip.popup.form:Any()
        chip.chevron:Paint(Differs(chip.own), not applies)
        W.Tip(chip.chevron, tip[1], L["This kind's own options. A blue dot: one of them isn't its default."])
        if not applies then chip.popup:Close() end
    end
    local rows = PlaceLine(bar, 1, bar.sources)

    local several = #lines > 1
    for i, line in ipairs(lines) do
        local chip = bar.specs[i]
        if not chip then
            chip = W.Chip(bar, "", nil,
                function() local l = Core.Lines()[i] return l and l.on end,
                function(on)
                    local l = Core.Lines()[i]
                    -- (one spec at a time: the lit one stays lit when clicked)
                    if l and (on or ns.db.multiSpec) then Core.SelectLine(l.key, on) Rerun() end
                    UpdateBar()
                end)
            W.Tip(chip, L["Spec"], L["The spec the route is for, by its own scores. With Several lit, the route is for every spec lit, as the choice beside it says: each its own route in the same list (an item they share shows once, the others say which spec they are for), or one route by their mean."],
                L["The specs are the lines set up in Forever Leveling BiS."])
            bar.specs[i] = chip
        end
        chip:SetLabel(line.label)
        chip:Update()
        chip:SetShown(several)
    end
    for i = #lines + 1, #bar.specs do bar.specs[i]:Hide() end
    bar.multi:Update()
    bar.multi:SetShown(several)
    bar.mix:Update()
    bar.mix:SetShown(several and ns.db.multiSpec or false)
    if several then
        local controls = {}
        for i = 1, #lines do controls[i] = bar.specs[i] end
        controls[#controls + 1] = bar.multi
        if ns.db.multiSpec then controls[#controls + 1] = bar.mix end
        rows = rows + PlaceLine(bar, rows + 1, controls)
    end

    bar.view:Update()
    bar.range:Update()
    bar.reset:SetShown(changed > 0)
    bar.more:SetOpen(ns.db.advancedOpen, Changed(MORE))
    rows = rows + PlaceLine(bar, rows + 1, { bar.view, bar.range }, { bar.more, bar.reset })

    local more = ns.db.advancedOpen and true or false
    bar.slots:SetShown(more)
    bar.quality:SetShown(more)
    bar.armor:SetShown(more)
    if more then
        bar.slots.chevron:Paint(Differs({ "slotsOff" }), false)
        bar.quality:Update()
        bar.armor:Update()
        rows = rows + PlaceLine(bar, rows + 1, { bar.slots, bar.quality, bar.armor })
    else
        bar.slots.popup:Close()
    end
    bar:SetHeight(TOP + rows * LINE + 2)

    -- (an open pop-up follows: what applies, and where its chip went)
    for _, owner in ipairs(bar.sources) do
        if owner.popup:IsShown() then owner.popup:Open(Anchor(owner)) end
    end
    if bar.slots.popup:IsShown() then bar.slots.popup:Open(Anchor(bar.slots)) end
end

---------------------------------------------------------------- shopping list

-- The status bar's Buy, while the auction addon can make lists: a
-- pop-up with each item the route buys at the auction house at the
-- character's level now, ticked, then the auction house's Left out by price
-- (when shown; not crafts), unticked; Make list replaces the auction addon's list
-- "TiboGearRoute: <character>" with the ticked ones, each by its exact name.
-- Not tested in game.
local SHOP_WIDTH = 340
local chosen = {} -- [key] = true|false: ticked or unticked by the player, until /reload

-- Whether shopping list item `item` is ticked: as the player left it, else
-- the route's are and those left out by price aren't.
local function Ticked(item)
    if chosen[item.key] ~= nil then return chosen[item.key] end
    return not item.missed
end

-- The route's auction house steps at the character's level now, once each,
-- then the auction sources the price caps leave out (`missed`); not what
-- the levels rule skips (result.skipped):
-- { { key, id, suffix, price, age, missed }, ... }.
local function ShopItems()
    local result = Core.status ~= "missing" and Core.status ~= "error" and Core.result
    local items, seen = {}, {}
    for _, step in ipairs(result and result.steps or {}) do
        local key = step.suffix and (step.id .. ":" .. step.suffix) or step.id
        if step.level <= result.level and step.source.type == "auction" and not seen[key] then
            seen[key] = true
            items[#items + 1] = { key = key, id = step.id, suffix = step.suffix, price = step.source.price,
                age = step.source.age }
        end
    end
    -- (a craft left out by price isn't bought here)
    for _, step in ipairs(result and result.missed or {}) do
        local key = step.suffix and (step.id .. ":" .. step.suffix) or step.id
        if step.source.type == "auction" and not seen[key] then
            seen[key] = true
            items[#items + 1] = { key = key, id = step.id, suffix = step.suffix, price = step.source.price,
                age = step.source.age, missed = true }
        end
    end
    return items
end

local function ShopTicked(shop)
    local n = 0
    for _, item in ipairs(shop.items) do
        if Ticked(item) then n = n + 1 end
    end
    return n
end

local function MakeList(shop)
    local terms, names, unknown = {}, {}, {}
    for _, item in ipairs(shop.items) do
        if Ticked(item) then
            -- (an item with a random suffix only by its whole name, "... of the Bear": the exact search
            -- finds nothing by the item's own)
            local name
            if item.suffix then
                name = Info(ns.Sources.ItemString(item.id, item.suffix))
            else
                name = Info(item.id) or ns.Catalog.Name(item.id)
            end
            if name then
                terms[#terms + 1] = ns.Market.SearchTerm(addonName, name)
                names[#names + 1] = name
            else
                unknown[#unknown + 1] = (ItemName(item.id))
            end
        end
    end
    local list = "TiboGearRoute: " .. (UnitName("player") or "?")
    if terms[1] then
        ns.Market.MakeList(addonName, list, terms)
        print(L["|cffffd100TiboGearRoute:|r shopping list \"%s\": %s"]:format(list, table.concat(names, ", ")))
    end
    if unknown[1] then
        print(L["|cffffd100TiboGearRoute:|r left out, its name isn't loaded yet (try again): %s"]:format(table.concat(unknown, ", ")))
    end
    shop:Close()
end

-- Fills the pop-up from the route as it is now.
local function FillShop(shop)
    shop.items = ShopItems()
    local y = 6
    local missed = shop.items[#shop.items] and shop.items[#shop.items].missed
    shop.note:SetText(missed and L["What the route buys at the auction house at your level, ticked, and what a price cap leaves out, unticked."]
        or shop.items[1] and L["What the route buys at the auction house at your level. Untick what you don't want."]
        or L["The route buys nothing at the auction house at your level."])
    shop.note:SetPoint("TOPLEFT", 10, -y)
    y = y + (shop.note:GetStringHeight() or 12) + 8
    for i, item in ipairs(shop.items) do
        local tick = shop.ticks[i]
        if not tick then
            tick = W.Tick(shop.content, SHOP_WIDTH - 30, "",
                -- (a tick past the items listed now is hidden, and does nothing)
                function() return shop.items[i] and Ticked(shop.items[i]) end,
                function(on)
                    if not shop.items[i] then return end
                    chosen[shop.items[i].key] = on and true or false
                    Kit.SetState(shop.make, ShopTicked(shop) > 0 and "normal" or "disabled")
                end)
            shop.ticks[i] = tick
        end
        local name = ItemName(item.id, item.suffix)
        -- (one left out by price: its price in the colour of a warning)
        tick.label:SetText(("%s  %s%s|r"):format(name, W.Hex(item.missed and C_EMPTY or C_MUTED), Money(item.price)))
        W.Tip(tick, name, AuctionText(item.price, item.age) .. (item.missed and ("\n" .. L["Left out by price"]) or ""))
        tick:ClearAllPoints()
        tick:SetPoint("TOPLEFT", 6, -y)
        tick:Update()
        tick:Show()
        y = y + 22
    end
    for i = #shop.items + 1, #shop.ticks do shop.ticks[i]:Hide() end
    shop.make:SetShown(shop.items[1] ~= nil)
    if shop.items[1] then
        shop.make:SetPoint("TOPLEFT", 10, -(y + 4))
        Kit.SetState(shop.make, ShopTicked(shop) > 0 and "normal" or "disabled")
        y = y + 32
    end
    shop:Fit(y)
end

local function MakeShop()
    local shop = W.Popup(frame, SHOP_WIDTH)
    shop.ticks = {}
    shop.note = W.Text(shop.content, "small")
    shop.note:SetWidth(SHOP_WIDTH - 38)
    shop.note:SetJustifyH("LEFT")
    shop.note:SetWordWrap(true)
    shop.make = W.Button(shop.content, L["Make list"], nil, 22, function() MakeList(shop) end)
    shop.make.kind = "primary"
    W.Tip(shop.make, L["Make list"], L["Replaces the auction addon's shopping list \"TiboGearRoute: <character>\" with the ticked items. Search it from the auction house's Shopping tab."])
    return shop
end

local function ToggleShop()
    local owner = frame.shop
    if not owner.popup then owner.popup = MakeShop() end
    if owner.popup:IsShown() then
        owner.popup:Close()
    else
        FillShop(owner.popup)
        owner.popup:Open("BOTTOMRIGHT", owner, "TOPRIGHT", 0, 4)
    end
end

---------------------------------------------------------------- the window

local function Create()
    -- (ns.db.window: where the window was left, { point, relativePoint, x, y },
    -- as this addon kept it before the kit did)
    if ns.db.window ~= nil then
        Kit.AdoptPlace("TiboGearRouteFrame", ns.db.window)
        ns.db.window = nil
    end
    -- (the kit's window: movable, closed by Esc, fitted to the screen, opens
    -- where it was left, fades in when it opens)
    frame = Kit.Shell("TiboGearRouteFrame", { width = WIDTH, height = HEIGHT, title = "TiboGearRoute",
        icon = W.ICON, strata = "HIGH", status = true, place = { "TOP", "TOP", -150, -120 },
        onClose = W.Safe(function() frame:Hide() end) })

    frame.subtitle = W.Text(frame, "small")
    frame.subtitle:SetPoint("LEFT", frame.title, "RIGHT", 10, -1)
    local settings = W.Button(frame, L["Settings"], nil, 24, function() ns.Settings.Toggle() end)
    settings:SetPoint("RIGHT", frame.close, "LEFT", -6, 0)
    W.Tip(settings, L["Settings"], L["How eagerly to swap and how far to plan, what the list shows, the addons the route is read from, and how big every Tibo window is and its theme."],
        L["The filters are on the bar above the list."])
    frame.settings = settings
    local vetoed = W.Button(frame, L["Vetoed"], nil, 24, function()
        mode = mode == "veto" and "route" or "veto"
        UI.Update()
    end)
    vetoed:SetPoint("RIGHT", settings, "LEFT", -4, 0)
    W.Tip(vetoed, L["Vetoed items"], L["Shows the items you vetoed instead of the route, to accept them again. Click again for the route."],
        L["Veto an item with the cross at its right."])
    frame.vetoed = vetoed
    local filters = Kit.FiltersButton(frame, L["Filters"], W.Safe(function()
        ns.db.filtersFolded = not ns.db.filtersFolded
        UpdateBar()
    end))
    filters:SetPoint("RIGHT", vetoed, "LEFT", -4, 0)
    frame.filters = filters
    frame.subtitle:SetPoint("RIGHT", filters, "LEFT", -8, -1) -- (cut, not run under the buttons)
    Kit.TitleBefore(frame.title, filters)

    CreateBar()

    -- (placed under the bar, or under the header with the bar folded away:
    -- UpdateBar)
    frame.list = Kit.Scroll(frame, ROW * 2)
    frame.list:SetPoint("TOPLEFT", frame.bar, "BOTTOMLEFT", 0, -8)
    frame.list:SetPoint("BOTTOMRIGHT", -(PAD + 10), 34)
    frame.list.content:SetWidth(LIST_WIDTH)
    -- (a pop-up of the bar goes with the window)
    frame:HookScript("OnHide", W.Safe(W.ClosePopup))

    frame.message = W.Text(frame, "header")
    frame.message:SetPoint("CENTER", frame.list, "CENTER")
    frame.message:SetWidth(LIST_WIDTH - 60)
    frame.message:SetJustifyH("LEFT")
    frame.message:SetWordWrap(true)
    frame.message:SetTextColor(C_MUTED[1], C_MUTED[2], C_MUTED[3])

    -- (the kit's status bar: the state on the left, Buy and Undo veto on
    -- the right: UI.Update places them)
    frame.note = frame.statusLine
    frame.shop = W.Button(frame, L["Buy"], nil, 18, ToggleShop)
    frame.shop:SetPoint("BOTTOMRIGHT", -PAD, 5)
    W.Tip(frame.shop, L["Shopping list"], L["A shopping list for the auction addon with what the route buys at the auction house at your level: untick what you don't want, then Make list."])
    frame.undo = W.Button(frame, L["Undo veto"], nil, 18, function()
        if undo then Accept(undo) end
    end)
    frame.undo:SetPoint("BOTTOMRIGHT", -PAD, 5)
end

-- Opens the window: the route is worked out again and shown.
local function Open()
    frame:Show()
    Core.Refresh()
    UI.Update()
end

local function Count(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

function UI.Update()
    if not (frame and frame:IsShown()) then return end
    UpdateBar()
    local failed = Core.status == "missing" or Core.status == "error"
    -- (while it works, the last route stays up)
    local result = not failed and Core.result
    local steps = result and result.steps or {}
    local vetoes = Core.Vetoed()
    local nVetoes = Count(vetoes)
    if nVetoes == 0 and mode == "veto" and not undo then mode = "route" end
    frame.vetoed:SetLabel(nVetoes > 0 and L["Vetoed (%d)"]:format(nVetoes) or L["Vetoed"])
    frame.vetoed:SetActive(mode == "veto")
    frame.undo:SetShown(undo ~= nil and vetoes[undo] == true)
    local canShop = ns.Market.Has("shoppingList")
    frame.shop:SetShown(canShop)
    -- (an open pop-up follows the route, worked out again in the background)
    local shop = frame.shop.popup
    if shop and shop:IsShown() then
        if canShop then FillShop(shop) else shop:Close() end
    end
    -- (Buy, Undo veto, then the kit's notice of missing addons,
    -- from the status bar's right end: the line stops 8 before them)
    local missing = MissingCount()
    frame.statusNotice:SetText(missing == 0 and "" or missing == 1 and L["1 addon missing"]
        or L["%d addons missing"]:format(missing))
    local right = PAD
    for _, button in ipairs({ frame.shop, frame.undo }) do
        if button:IsShown() then
            button:ClearAllPoints()
            button:SetPoint("BOTTOMRIGHT", -right, 5)
            right = right + button:GetWidth() + 4
        end
    end
    right = right > PAD and right + 4 or 20
    frame.statusNotice:ClearAllPoints()
    frame.statusNotice:SetPoint("BOTTOMRIGHT", -right, 9)
    if missing > 0 then right = right + (frame.statusNotice:GetStringWidth() or 0) + 8 end
    frame.note:SetWidth(WIDTH - 32 - math.max(32, right))
    frame.subtitle:SetText(result and L["Level %d to %d"]:format(result.level, result.maxLevel) or "")

    local lines, shown, message = {}, 0, ""
    if mode == "veto" then
        local ids = {}
        for id in pairs(vetoes) do ids[#ids + 1] = id end
        table.sort(ids, function(a, b) return ItemName(KeyParts(a)) < ItemName(KeyParts(b)) end)
        if ids[1] then lines[1] = { header = true, title = L["Vetoed items"], count = #ids } end
        for _, id in ipairs(ids) do lines[#lines + 1] = { vetoed = id } end
        message = ids[1] and "" or L["No vetoed items.\n\nVeto an item of the route with the cross at its right."]
    elseif Core.status == "missing" then
        message = MissingText()
        if message == "" then message = L["Pick a spec in Forever Leveling BiS: the route is worked out for it."] end
    elseif Core.status == "error" then
        message = L["Something went wrong:\n%s"]:format(tostring(Core.error))
    elseif not result then
        message = L["Working out the route...\n%s"]:format(Core.progressShown or "")
    else
        local dungeons = {}
        for _, d in ipairs(ns.Sources.DungeonList()) do dungeons[d.name] = d.level end
        local skipped = ns.db.showSkipped and result.skipped or nil
        lines, shown = View.Lines(steps, { view = ns.db.view, range = ns.db.range, level = result.level,
            folded = ns.db.folded, dungeons = dungeons, missed = result.missed, skipped = skipped })
        if (result.missed and result.missed[1]) or (skipped and skipped[1]) then
            message = ""
        elseif #steps == 0 then
            message = result.loading == 0 and L["Nothing to change: what you wear lasts."] or ""
        elseif shown == 0 then
            message = ns.db.range == "now" and L["Nothing to get at your level."] or L["Nothing to get in the next 5 levels."]
        end
    end
    frame.message:SetText(message)
    Draw(lines)

    -- The state, always: still working, still loading (the list may change), or complete.
    local note = ""
    if result and Core.progressShown then
        note = Core.progressShown
    elseif result and not result.complete then
        note = L["Loading %d items, the route may change..."]:format(result.loading)
    elseif result then
        local late = false
        for _, step in ipairs(steps) do late = late or step.level > result.weightsTo end
        local count = #steps == 1 and L["1 step"] or L["%d steps"]:format(#steps)
        if shown < #steps and mode == "route" then count = L["%s, %d shown"]:format(count, shown) end
        local specs = table.concat(result.specs, " + ")
        if result.average then specs = L["Average: %s"]:format(specs) end
        local parts = { W.Hex(C_BOUND) .. L["Complete"] .. "|r", specs, count }
        if late then parts[#parts + 1] = L["* stat weights change after level %d"]:format(result.weightsTo) end
        note = table.concat(parts, "  ·  ")
    end
    frame.note:SetText(note)
end

-- The job's progress line alone (Core.progress), without redrawing the list.
function UI.Progress()
    if not (frame and frame:IsShown()) then return end
    if Core.result and Core.progressShown and Core.status ~= "missing" and Core.status ~= "error" then
        frame.note:SetText(Core.progressShown)
    else
        UI.Update()
    end
end

-- The settings changed elsewhere (or the spec lines did): the bar and the
-- settings panel follow.
function UI.UpdateSettings()
    if frame and frame:IsShown() then UpdateBar() end
    ns.Settings.Update()
end

function UI.IsShown()
    return frame ~= nil and frame:IsShown()
end

function UI.Frame()
    return frame
end

function UI.Toggle()
    if not frame then
        Create()
        Open()
        if ns.db.panelOpen then ns.Settings.Toggle() end
    elseif frame:IsShown() then
        frame:Hide()
    else
        Open()
        ns.Settings.Update()
    end
end

---------------------------------------------------------------- commands

SLASH_TIBOGEARROUTE1 = "/tgr"
SLASH_TIBOGEARROUTE2 = "/tibogearroute"
local function Command(msg)
    msg = (msg or ""):lower()
    local shown = frame and frame:IsShown()
    if msg:match("^%s*debug") then
        Core.Dump()
        local d = ns.db.debug
        print(("TiboGearRoute: %s | BiS API %s | QuestieDB items %s | with a source %d | wearable %d | loading %d | set aside %d | missing %d | steps %d")
            :format(tostring(d.status), tostring(d.bisApi), tostring(d.questieItems), d.itemsWithSource, d.wearable,
                d.loading, d.setAside, d.missing, #d.route))
        print("TiboGearRoute: " .. ns.Sources.FullScanText())
        print("TiboGearRoute: the full dump is saved on /reload (SavedVariables/TiboGearRoute.lua).")
    elseif msg:match("^%s*reset") then
        if not shown then UI.Toggle() end
        Core.Reset()
    elseif msg:match("^%s*refresh") then
        if not shown then UI.Toggle() end
        Core.Refresh(true)
    elseif msg:match("^%s*shot") then
        -- (a screenshot of the window with its settings, to check its look from outside the game)
        if not shown then UI.Toggle() end
        ns.Settings.Show()
        C_Timer.After(2, W.Safe(function()
            if type(Screenshot) == "function" then Screenshot() end
        end))
    else
        UI.Toggle()
    end
end

-- (an error is kept in the saved dump too: ns.db.uiError)
SlashCmdList.TIBOGEARROUTE = function(msg)
    if ns.db then ns.db.lastCommand = date("%H:%M:%S") .. " " .. tostring(msg) end
    W.Safe(Command)(msg)
end

-- While the window is open, follow gear, level, spec and quest changes.
local queued = false
local function Changed()
    if queued or not (frame and frame:IsShown()) then return end
    queued = true
    C_Timer.After(1, W.Safe(function()
        queued = false
        if frame:IsShown() then
            UI.UpdateSettings() -- (the spec lines may have changed)
            Core.Changed()
        end
    end))
end

-- While the window is open, follow the price addon's new prices (a scan): the
-- auction house steps change. It may tell many times in a row during a scan,
-- so the route is worked out again once it has been quiet for PRICES_QUIET
-- seconds. Not tested in game.
local PRICES_QUIET = 3
local pricesAt, pricesQueued = 0, false
local function PricesWait()
    local left = PRICES_QUIET - (GetTime() - pricesAt)
    if left > 0 then
        C_Timer.After(left, W.Safe(PricesWait))
        return
    end
    pricesQueued = false
    if frame and frame:IsShown() then Core.Refresh() end
end
local function PricesChanged()
    pricesAt = GetTime()
    if pricesQueued or not (frame and frame:IsShown()) then return end
    pricesQueued = true
    C_Timer.After(PRICES_QUIET, W.Safe(PricesWait))
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("QUEST_TURNED_IN")
W.On(events, "OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        TiboHub.Scores.OnChanged(Changed)
        TiboHub.Prices.OnChanged(addonName, PricesChanged)
        ns.Sources.WatchFullScans()
    elseif frame and frame:IsShown() then
        -- (a quest turned in: its rewards are no longer a source)
        Core.Refresh()
    end
end)
