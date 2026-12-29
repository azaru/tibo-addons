local addonName, ns = ...

-- The window (/tgr, /tibogearroute), in TiboKit's look (Widgets.lua).
--   header       the level range, or, with another character of yours
--                known, the character whose route shows (Others.lua: as it
--                was last worked out there, to look at and to buy for);
--                Filters (folds the bar away), Vetoed, Settings
--   filter bar   every filter, without labels: the kinds of source, each
--                with its own options in a pop-up, the goal and the specs
--                (they change the route), how the list is grouped and which levels show
--                (the list only), More's line, Reset (see "filter bar")
--   list         the steps under folding headers. A step:
--                  [icon] Item name                   +13.4 (+18%)
--                         Legs · Quest: Name          until level 38
--                (a step bought or crafted at a price, with "Show gold per
--                point": "1g 20s/point · until level 38" at the right)
--                Hover: the item's tooltip, what it replaces, the source.
--                Shift-click links it; a right-click, while the auction
--                house is open, searches it there. The cross at its right
--                vetoes it: a vetoed item is never planned again.
--                With the auction's "Show what the caps leave out", a
--                "Left out by price" group after Now: the upgrades a price
--                cap leaves out now, each with its cost per point. With
--                Swapping's "Show skipped upgrades", a "Skipped for a better
--                one" group after that: what the levels rule skips now, each
--                with the level the better one comes at.
--                With a twink's goal (Core.Twink) the list is its final
--                set (Route.Set): under each piece, set in, its best
--                enchant (Enchants.lua), with who makes it and what it
--                costs; and last, what is worn already. A click on a
--                line opens its alternatives under it, set in, each with
--                Use, which puts it in the set (Core.Swap).
--   what shows   a drop-down list: the route; the vetoed items, to accept
--                them again; or what is to be crafted: the route's crafts
--                (whoever makes them, in the level range picked) and what
--                this character is to craft for the account's others
--                (Others.lua), each of those with what is left to do for it,
--                its materials on hover, and Done to cross it out
--   footer       the state: working, loading (the list may change), complete;
--                on its right Buy (while the auction addon can make lists:
--                see "shopping list"), Undo veto, and the kit's red notice
--                while addons are missing (Settings' Addons section says
--                which)
-- The route is worked out again while the window, or the auction house's tab
-- (AuctionTab.lua; UI.IsShown: either), is open when gear, level,
-- spec, quests or the price addon's prices change.
-- /tgr debug | reset | refresh | shot (a screenshot of the window, for
-- checking how it looks).
-- Where the window opens is TiboKit's to keep (TiboKitDB); an ns.db.window
-- of this addon's is handed to it the first time the window is made. So is
-- its size: the player resizes it with the kit's grip in its bottom right
-- corner, on both axes (MIN_WIDTH, MIN_HEIGHT), and UI.Update draws it at
-- each size: the list taller, its rows, the bar's lines and the status line
-- wider.
-- Its texts are in the player's language (ns.L, Locale.lua); /tgr debug's
-- lines stay English, for bug reports.
-- License: GPL-3.0-or-later.

local UI = {}
ns.UI = UI

local Core, W, View, Others, Shopping, L = ns.Core, ns.W, ns.View, ns.Others, ns.Shopping, ns.L
local ItemName, AuctionText = Shopping.ItemName, Shopping.AuctionText
local Kit = TiboKit
local C_GOLD, C_MUTED, C_BOUND, C_EMPTY, C_WHITE = Kit.C_GOLD, Kit.C_MUTED, Kit.C_BOUND, Kit.C_EMPTY, Kit.C_WHITE

-- (the kit's header is 22 pixels taller than the old title band: the window
-- grows by as much, so that the list keeps its height)
local WIDTH, HEIGHT, PAD = 580, 642, 12
-- (the player resizes it with the kit's grip, down to where the header's
-- controls still leave a few letters of the title, the bar's widest line
-- fits beside More and Reset, the widest pop-up (the dungeons', 520) fits
-- in the bar, and some rows of the list show under the bar at its tallest)
local MIN_WIDTH, MIN_HEIGHT, MAX_SIZE = 544, 460, 4000
local GRIP = 28 -- the status bar's right end keeps the kit's grip clear, as the kit's notice does
local ROW, HEADER = 38, 24
local ENCHANT = 28 -- how far an enchant's line is set in under its piece, and an alternative's under what it is for
-- (where a row's right-hand texts end: before the cross; before the sign of its alternatives too; before Use)
local RIGHT, RIGHT_SIGN, RIGHT_USE = 40, 54, 78

local frame

-- The list's width (its rows' and headers') and the bar's, at the window's
-- width.
local function ListWidth() return frame:GetWidth() - 2 * PAD - 10 end
local function BarWidth() return frame:GetWidth() - 2 * PAD end
local rows, headers = {}, {}
-- (whether the auction house is open: a right-click on a step searches it there)
local auctionOpen = false
local mode = "route" -- or "veto": the vetoed items; "craft": what to craft, for this character and the others
local open = {}      -- the places whose alternatives show (View.Lines' `open`), while the game runs
local undo           -- the item vetoed last, while it can be undone
local viewing        -- the other character whose route shows, nil: this one's

-- The route that shows: Core.result, or the one kept for `viewing`; nil
-- without one.
local function Shown()
    if viewing then return Others.Route(viewing) end
    return Core.status ~= "missing" and Core.status ~= "error" and Core.result or nil
end

local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local Icon = (C_Item and C_Item.GetItemIconByID) or GetItemIcon

---------------------------------------------------------------- texts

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
UI.RingColour = RingColour

local VENDOR_KIND = { ordinary = L["Vendor"], limited = L["Vendor (limited stock?)"],
    reputation = L["Reputation vendor"], battleground = L["Battleground vendor"], pvp = L["PvP rank vendor"] }

-- A source as text: its kind in the kind's colour, then where (`short`:
-- without the dungeon's name, under that dungeon's header).
local Money = W.Money

-- The age `age` (days) an item of the route that shows was last seen at: a
-- route kept for another character has it as of then.
local function AgeNow(age)
    return viewing and age + math.max(0, math.floor((time() - Shown().at) / 86400)) or age
end

-- (the professions SkillData.lua has, and those of quests and crafts that bind)
local PROFESSION = { [129] = L["First Aid"], [164] = L["Blacksmithing"], [165] = L["Leatherworking"], [171] = L["Alchemy"],
    [182] = L["Herbalism"], [185] = L["Cooking"], [186] = L["Mining"], [197] = L["Tailoring"], [202] = L["Engineering"],
    [333] = L["Enchanting"], [356] = L["Fishing"], [393] = L["Skinning"] }

-- (by TiboHub.Items.Npc's `rank`)
local RANK = { L["elite"], L["rare elite"], L["boss"], L["rare"] }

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
        if s.honor then where = L["rank %d, %d honor"]:format(s.rank, s.honor) .. ", " .. where end
    elseif s.type == "auction" then
        kind, where = L["Auction house"], AuctionText(s.price, AgeNow(s.age))
    elseif s.type == "owned" then
        kind, where = s.where == "bank" and L["In your bank"] or L["In your bags"], L["equip it"]
        if s.where == "worn" then kind, where = L["You wear it"], "" end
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
        -- (its materials' cost: Sources.lua's CraftCost, when it could tell it whole)
        if s.price then where = L["%s, materials %s"]:format(where, Money(s.price)) end
    elseif s.type == "drop" then
        kind, where = L["Open-world drop"], ("%s (%s)"):format(s.name or "?", RANK[s.rank] or "?") .. (s.zone and ", " .. s.zone or "")
        if s.token then
            local token = Info(s.token) or ns.Catalog.Name(s.token) or tostring(s.token)
            if s.tokenPrice then token = L["%s, %s at the auction house"]:format(token, Money(s.tokenPrice)) end
            where = L["%s: give %s what drops (%s)"]:format(where, s.to or "?", token)
        end
    else
        -- (Dungeon Journal's English name for a dungeon's ordinary enemies, as a boss)
        local boss = s.boss == ns.DungeonSource.TRASH and L["Trash Drops"] or s.boss
        kind, where = short and L["Drop"] or L["Dungeon"], short and (boss or "?") or ("%s, %s"):format(s.dungeon or "?", boss or "?")
        if s.chance then where = where .. (s.chance < 10 and " (%.1f%%)" or " (%.0f%%)"):format(s.chance) end
    end
    -- (a profession this character lacks: a twink's set)
    if s.needs then
        where = where .. W.Hex(C_EMPTY) .. " " .. L["needs %s (%d)"]:format(PROFESSION[s.needs[1]] or "?", s.needs[2]) .. "|r"
    end
    return ("%s%s|r %s"):format(W.Hex(W.SOURCE[s.type] or C_MUTED), kind, where)
end

-- (a quest of a twink's set: the experience it gives may take the character past its level)
local function Lasts(step)
    if step.fixed then return L["for PvP"] end
    if step.final then
        return step.source.type == "quest" and W.Hex(C_EMPTY) .. L["gives experience"] .. "|r" or L["final set"]
    end
    return step.untilLevel and L["until level %d"]:format(step.untilLevel) or L["to the end"]
end
UI.Lasts = Lasts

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
UI.Gain = Gain

-- Enchant `e` (Enchants.lua's) as text: on the piece already, or who makes
-- it and what it costs, or the quest that gives it.
local function EnchantText(e)
    if e.done then return W.Hex(C_BOUND) .. L["already on it"] .. "|r" end
    local parts = { W.Hex(W.SOURCE.craft) .. L["Enchantment"] .. "|r" }
    if e.quest then
        parts[1] = W.Hex(W.SOURCE.quest) .. L["Quest"] .. "|r" .. (e.quest.name and " " .. e.quest.name or "")
        if e.quest.level then parts[2] = L["asks for level %d"]:format(e.quest.level) end
    elseif e.buy then
        parts[1] = W.Hex(W.SOURCE.auction) .. L["Auction house"] .. "|r " .. AuctionText(e.price, AgeNow(e.age))
    elseif e.by then
        parts[2] = L["%s can make it"]:format(e.by:match("^[^-]+"))
    elseif e.skill then
        parts[2] = L["to have made (skill %d)"]:format(e.skill)
    end
    if e.above then parts[#parts + 1] = L["put on by a level %d character"]:format(e.above) end
    if e.price and not e.buy then parts[#parts + 1] = L["materials %s"]:format(Money(e.price)) end
    if e.other then parts[#parts + 1] = W.Hex(C_EMPTY) .. L["replaces the one on it"] .. "|r" end
    return table.concat(parts, "  ·  ")
end

-- What alternative `a` (step.alternatives', enchant.more's) is to what the set has: easier, or only cheaper; nil for neither.
local function Easier(a)
    if a.original then return W.Hex(C_MUTED) .. L["the set's first pick"] .. "|r" end
    return a.easier and W.Hex(C_BOUND) .. (a.easier == "price" and L["much cheaper"] or L["easier to get"]) .. "|r" or nil
end

-- What the closed line of `of` (a step or an enchant) says of its alternatives `list`: that the player picked it, or
-- the best easier one when it is hard to get, or much cheaper one when it costs money; nil for nothing.
local function Hint(of, list)
    if of.instead then return W.Hex(C_GOLD) .. L["your pick"] .. "|r" end
    for _, a in ipairs(list or {}) do
        if a.easier == "price" or a.easier and of.hard then
            return W.Hex(C_BOUND) .. (a.easier == "price" and L["cheaper: %+.1f"] or L["easier: %+.1f"]):format(a.diff) .. "|r"
        end
    end
end

-- "1g 20s per point" (`short`: "1g 20s/point"): what each score point a
-- step with a price (bought, or a craft's materials) adds costs; nil when it
-- costs nothing.
local function PerPoint(step, short)
    local price, gain = step.source.price, step.gain or (step.score - step.prevScore)
    if not price or gain <= 0 then return nil end
    return (short and L["%s/point"] or L["%s per point"]):format(Money(math.floor(price / gain + 0.5)))
end
UI.PerPoint = PerPoint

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
UI.MissingText = MissingText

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
    Core.Refresh(nil, "veto")
    UI.Update()
end

local function Accept(id)
    Core.Veto(id, false)
    if undo == id then undo = nil end
    Core.Refresh(nil, "veto undone")
    UI.Update()
end

-- Puts alternative `a` in the set instead of `step`'s piece or, with `enchant`, its enchant; the
-- set's own one back when that is what `a` is.
local function Use(a, step, enchant)
    if enchant then
        Core.Swap(ns.Enchants.Place(step, enchant.instead or enchant.spell), not a.original and a.spell or nil)
    else
        Core.Swap(step.instead and step.instead.place or ns.Route.Place(step.group, step), not a.original and ns.Route.Key(a) or nil)
    end
    Core.Refresh(nil, "swap")
    UI.Update()
end

---------------------------------------------------------------- list lines

-- Whether a right-click on a step searches it now.
local function CanSearch()
    return auctionOpen and Shopping.SearchBar() ~= nil
end

-- A line of the game tooltip in colour `c` (TiboKit's palette).
local function TipLine(text, c, wrap)
    GameTooltip:AddLine(text, c[1], c[2], c[3], wrap)
end

-- The tooltip's lines for what one craft of recipe `recipe` takes, each with
-- how many this character holds; none when that isn't known.
local function MaterialLines(recipe)
    for _, m in ipairs(ns.Sources.Materials(recipe) or {}) do
        local held = Others.Held(m.itemID)
        TipLine(L["%d/%d %s"]:format(math.min(held, m.count), m.count, (ItemName(m.itemID))),
            held >= m.count and C_BOUND or C_MUTED)
    end
end

-- The tooltip's lines for alternatives `list`, each named by Named(a), and how to see them.
local function ChoiceLines(list, title, Named)
    if not (list and list[1]) then return end
    TipLine(title, C_WHITE)
    for _, a in ipairs(list) do
        local parts = { Named(a) .. (a.fixed and "" or ("  %+.1f"):format(a.diff)) }
        parts[2] = Easier(a)
        local price = a.source and a.source.price or a.price
        if price then parts[#parts + 1] = Money(price) end
        TipLine(table.concat(parts, "  ·  "), C_MUTED)
    end
end

-- The tooltip's lines for alternative `a` of step `step`'s piece, or of its enchant.
local function ChoiceTip(a, step, enchant)
    local name = enchant and Shopping.EnchantName(enchant) or ItemName(step.id, step.suffix)
    TipLine(a.fixed and L["TiboGearRoute: instead of %s"]:format(name)
        or L["TiboGearRoute: instead of %s, %+.1f points"]:format(name, a.diff), C_GOLD, true)
    TipLine(enchant and EnchantText(a) or SourceText(a.source), C_WHITE, true)
    local recipe = enchant and not a.buy and a.recipe or a.source and a.source.type == "craft" and a.source.recipe
    if recipe then MaterialLines(recipe) end
    if Easier(a) then TipLine(Easier(a), C_WHITE) end
    if not enchant and step.set then
        TipLine(L["%s is one of %d pieces of an item set: without it they lose a bonus, counted here."]:format(name, step.set.pieces),
            C_MUTED, true)
    end
    if not viewing then TipLine(L["Use puts it in the set, and the rest is worked out again around it."], C_MUTED, true) end
end

-- The tooltip of a step's enchant, `row`'s, or of an alternative to it.
local function EnchantTip(row)
    local e = row.choice or row.enchant
    if e.item then
        GameTooltip:SetHyperlink("item:" .. e.item)
    elseif GameTooltip.SetSpellByID then
        GameTooltip:SetSpellByID(e.spell)
    else
        GameTooltip:SetHyperlink("spell:" .. e.spell)
    end
    GameTooltip:AddLine(" ")
    if row.choice then return ChoiceTip(row.choice, row.step, row.enchant) end
    TipLine((e.instead and L["TiboGearRoute: the enchantment you picked for %s"] or L["TiboGearRoute: the best enchantment for %s"]):format((ItemName(row.step.id, row.step.suffix))), C_GOLD, true)
    TipLine(EnchantText(e), C_WHITE, true)
    if not e.done and not e.buy and e.recipe then MaterialLines(e.recipe) end
    if not e.done and e.quest and (e.quest.level or 0) > (Shown().twink or 0) then
        TipLine(L["This character can't do that quest: another one that has the level does it and puts it on the piece in a trade."],
            C_MUTED, true)
    end
    ChoiceLines(e.more, L["The next best:"], Shopping.EnchantName)
    if row.fold then TipLine(L["Click: show or hide its alternatives."], C_MUTED, true) end
end

local function Row(i)
    if rows[i] then return rows[i] end
    local row = CreateFrame("Button", nil, frame.list.content)
    row:SetHeight(ROW - 2) -- (its width: Draw's)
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
    -- (an order's: what this character is to craft for another)
    row.done = W.Button(row, L["Done"], 60, 20, function()
        if not row.order then return end
        Others.Mark(row.order.to, row.order.id, "done")
        UI.Update()
    end)
    row.done:SetPoint("RIGHT", -8, 0)
    W.Tip(row.done, L["Take it off the list"], L["It also goes by itself once the character it is for has the item."])
    -- (an alternative's)
    row.use = W.Button(row, L["Use"], 60, 20, function()
        if row.choice then Use(row.choice, row.step, row.enchant) end
    end)
    row.use:SetPoint("RIGHT", -8, 0)
    W.Tip(row.use, L["Put it in the set"], L["The set is worked out again with it in place of the other, which stays here to go back to."])
    -- (whether the line's alternatives show: a click on it turns it)
    row.sign = W.Text(row, "header")
    row.sign:SetPoint("RIGHT", -34, 0)
    row.sign:SetTextColor(C_MUTED[1], C_MUTED[2], C_MUTED[3])
    W.On(row, "OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.enchant then
            EnchantTip(self)
            GameTooltip:Show()
            return
        end
        GameTooltip:SetHyperlink(self.suffix and ns.Sources.ItemString(self.id, self.suffix) or "item:" .. self.id)
        local step = self.step
        GameTooltip:AddLine(" ")
        if self.choice then
            ChoiceTip(self.choice, step)
        elseif step then
            if step.missed then
                TipLine(step.level <= Shown().level and L["TiboGearRoute: left out by your price caps"]
                    or L["TiboGearRoute: at level %d, left out by your price caps"]:format(step.level), C_EMPTY)
            elseif step.skipped then
                TipLine(L["TiboGearRoute: skipped, %s comes at level %d"]:format(
                    (ItemName(step.betterId, step.betterSuffix)), step.betterLevel), C_MUTED, true)
            elseif step.fixed then
                TipLine(L["TiboGearRoute: always in a twink's set, for what its use does in PvP: it has no stats to score"], C_GOLD, true)
            elseif step.source.where == "worn" then
                TipLine(L["TiboGearRoute: nothing you can get beats it at level %d"]:format(Shown().maxLevel), C_GOLD, true)
            elseif step.final then
                TipLine(L["TiboGearRoute: final set at level %d; you can have it from level %d"]:format(Shown().maxLevel,
                    step.level), C_GOLD, true)
                if step.source.type == "quest" then
                    TipLine(L["Handing the quest in gives experience: make sure it doesn't take you past level %d."]:format(
                        Shown().maxLevel), C_EMPTY, true)
                end
            else
                TipLine(step.level <= Shown().level and L["TiboGearRoute: now, kept %s"]:format(Lasts(step))
                    or L["TiboGearRoute: at level %d, kept %s"]:format(step.level, Lasts(step)), C_GOLD)
            end
            TipLine(SourceText(step.source), C_WHITE, true)
            if step.source.type == "craft" then MaterialLines(step.source.recipe) end
            if step.instead then
                TipLine(L["Your pick instead of %s"]:format((ItemName(step.instead.id, step.instead.suffix))), C_GOLD, true)
            end
            if step.set then
                TipLine(L["%d pieces of its item set, which add %.1f points together"]:format(step.set.pieces, step.set.score), C_GOLD, true)
            end
            if PerPoint(step) then TipLine(PerPoint(step), C_WHITE, true) end
            if step.source.where ~= "worn" then
                TipLine(step.prevId and L["Replaces %s"]:format((ItemName(step.prevId))) or L["Fills an empty slot"], C_WHITE, true)
            end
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
            for _, own in ipairs(not step.fixed and step.specs or {}) do
                TipLine(own.betterLevel and L["%s: %s, a better one at level %d"]:format(own.label, Gain(own), own.betterLevel)
                    or own.prevId and L["%s: %s at level %d, kept %s, replaces %s"]:format(own.label, Gain(own), own.level,
                    Lasts(own), (ItemName(own.prevId)))
                    or L["%s: %s at level %d, kept %s, replaces nothing"]:format(own.label, Gain(own), own.level, Lasts(own)),
                    C_MUTED, true)
            end
            ChoiceLines(step.alternatives, L["Alternatives:"], function(a) return (ItemName(a.id, a.suffix)) end)
            if self.fold then TipLine(L["Click: show or hide its alternatives."], C_MUTED, true) end
            TipLine(viewing and L["Shift-click: link in chat."]
                or L["Shift-click: link in chat. The cross vetoes it (never planned again)."], C_MUTED, true)
        elseif self.order then
            TipLine(L["TiboGearRoute: to craft for %s"]:format(self.order.to), C_GOLD)
            TipLine(Others.State(self.order), C_WHITE, true)
            if not self.order.made then MaterialLines(self.order.recipe) end
        else
            TipLine(L["Vetoed: never planned."], C_EMPTY)
            TipLine(L["Accept puts it back."], C_MUTED, true)
        end
        if CanSearch() then
            TipLine(L["Right-click: search it at the auction house."], C_MUTED, true)
        end
        GameTooltip:Show()
    end)
    W.On(row, "OnLeave", function() GameTooltip:Hide() end)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    W.On(row, "OnClick", function(self, button)
        if self.fold and button ~= "RightButton" and not IsModifiedClick("CHATLINK") then
            open[self.fold] = not open[self.fold] or nil
            GameTooltip:Hide()
            UI.Update()
            return
        end
        if not self.id then return end -- (an enchanter's enchant: nothing to link nor to search)
        local name, link = Info(self.suffix and ns.Sources.ItemString(self.id, self.suffix) or self.id)
        if button ~= "RightButton" then
            if link and IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(link) end
        elseif CanSearch() then
            -- (with its random suffix by its whole name, "... of the Bear"; without one, by the item's, so
            -- every suffix shows)
            name = name or not self.suffix and ns.Catalog.Name(self.id)
            if name then Shopping.SearchGame(name) end
        end
    end)
    rows[i] = row
    return row
end

local function Header(i)
    if headers[i] then return headers[i] end
    local h = CreateFrame("Button", nil, frame.list.content)
    h:SetHeight(HEADER - 2) -- (its width: Draw's)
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

-- What every kind of line sets on `row`: where its right-hand texts end (`right`), whether its
-- alternatives `list` can be shown and are (`place`: View.Lines' `open`), and the alternative it is, if any.
local function DrawFold(row, right, place, list, choice)
    local fold = list and list[1] and place or nil
    row.fold, row.choice = fold, choice
    row.sign:SetText(fold and (open[fold] and "-" or "+") or "")
    row.gain:SetPoint("TOPRIGHT", -right, -5)
    row.lasts:SetPoint("BOTTOMRIGHT", -right, 5)
    row.icon:SetAlpha(choice and 0.6 or 1)
    row.use:SetShown(choice ~= nil and not viewing)
end

-- Fills `row` with alternative `a` to step `step`'s piece, or to its enchant `e`.
local function DrawChoice(row, a, step, e)
    local Texture = (C_Spell and C_Spell.GetSpellTexture) or GetSpellTexture
    DrawFold(row, viewing and RIGHT or RIGHT_USE, nil, nil, a)
    local id = e and a.item or a.id
    row.id, row.suffix, row.step, row.order, row.enchant = id, a.suffix, step, nil, e
    row.key = step.id -- (its piece's: the veto cross is hidden)
    local name, quality
    if id then name, quality = ItemName(id, a.suffix) end
    row.icon:SetTexture(id and Icon(id) or Texture and Texture(a.spell) or nil)
    row.ring:SetColorTexture(RingColour(quality))
    row.name:SetText(e and Shopping.EnchantName(a) or name)
    row.sub:SetText(e and EnchantText(a) or SourceText(a.source))
    row.gain:SetText(a.fixed and "" or W.Hex(a.diff > 0 and C_BOUND or C_MUTED) .. ("%+.1f"):format(a.diff) .. "|r")
    row.chip:Hide()
    row.lasts:SetText(Easier(a) or "")
    row.veto:Hide()
    row.accept:Hide()
    row.done:Hide()
    row:Show()
end

-- Fills `row` with enchant `e` of step `step`, a line of a twink's set.
local function DrawEnchant(row, e, step)
    local Texture = (C_Spell and C_Spell.GetSpellTexture) or GetSpellTexture
    row.id, row.suffix, row.step, row.order, row.enchant = e.item, nil, step, nil, e
    row.key = step.id -- (its piece's: the veto cross is hidden)
    row.icon:SetTexture(e.item and Icon(e.item) or Texture and Texture(e.spell) or nil)
    row.ring:SetColorTexture(RingColour(e.item and select(2, ItemName(e.item))))
    row.name:SetText(Shopping.EnchantName(e))
    row.sub:SetText(EnchantText(e))
    row.gain:SetText(W.Hex(C_BOUND) .. ("%+.1f"):format(e.score) .. "|r")
    row.chip:SetSize(row.gain:GetStringWidth() + 10, 16)
    row.chip:Show()
    -- (one on the piece already needs no other)
    local more = not e.done and e.more or e.instead and e.more or nil
    DrawFold(row, RIGHT_SIGN, step.group .. ":" .. step.slot .. ":enchant", more)
    row.lasts:SetText(more and Hint(e, more) or "")
    row.veto:Hide()
    row.accept:Hide()
    row.done:Hide()
    row:Show()
end

-- Whether what `step` of route `result` scores is by stat weights that change by then (a twink's set: by its level).
local function Provisional(step, result)
    return not step.fixed and (result.twink or step.level) > result.weightsTo
end

-- Fills the list from `lines`: { header = true, ... }, { step = ... },
-- { enchant = ..., step = ... }, { choice = ..., step = ..., enchant = ... } (View.Lines),
-- { order = ... } (Others.Orders) or { vetoed = item ID }.
local function Draw(lines)
    local nRows, nHeaders, y = 0, 0, 0
    local result = Shown()
    local width = ListWidth()
    frame.list.content:SetWidth(width)
    for _, line in ipairs(lines) do
        if line.header then
            nHeaders = nHeaders + 1
            local h = Header(nHeaders)
            if y > 0 then y = y + 8 end
            h:SetPoint("TOPLEFT", 0, -y)
            h:SetWidth(width)
            y = y + HEADER
            h.key = line.key
            Kit.Color(h.bar, line.muted and C_MUTED or line.source and W.SOURCE[line.source] or C_GOLD)
            h.title:SetText(line.title)
            h.count:SetText((line.note and (L["levels %s"]:format(line.note) .. "  ·  ") or "")
                .. (line.count == 1 and L["1 item"] or L["%d items"]:format(line.count)))
            h.sign:SetText(line.key and (line.folded and "+" or "-") or "")
            h:Show()
        elseif line.choice then
            nRows = nRows + 1
            local row, inset = Row(nRows), line.enchant and 2 * ENCHANT or ENCHANT
            row:SetPoint("TOPLEFT", inset, -y)
            row:SetWidth(width - inset)
            y = y + ROW
            DrawChoice(row, line.choice, line.step, line.enchant)
        elseif line.enchant then
            nRows = nRows + 1
            local row = Row(nRows)
            row:SetPoint("TOPLEFT", ENCHANT, -y)
            row:SetWidth(width - ENCHANT)
            y = y + ROW
            DrawEnchant(row, line.enchant, line.step)
        else
            nRows = nRows + 1
            local row = Row(nRows)
            row:SetPoint("TOPLEFT", 0, -y)
            row:SetWidth(width)
            y = y + ROW
            local step, order = line.step, line.order
            -- (a vetoed line: its key, an item or one random suffix of it)
            local id, suffix = step and step.id or order and order.id, step and step.suffix
            if not id then id, suffix = KeyParts(line.vetoed) end
            row.id, row.suffix, row.step, row.order, row.enchant = id, suffix, step, order, nil
            row.key = suffix and (id .. ":" .. suffix) or id
            local listed = step and mode == "route" and step.alternatives or nil
            DrawFold(row, step and step.final and RIGHT_SIGN or RIGHT, step and step.group .. ":" .. tostring(step.slot), listed)
            local name, quality = ItemName(id, suffix)
            row.icon:SetTexture(Icon(id))
            row.ring:SetColorTexture(RingColour(quality))
            row.name:SetText(name)
            local worn = step ~= nil and step.source.where == "worn"
            row.veto:SetShown(step ~= nil and not viewing and not worn)
            row.accept:SetShown(line.vetoed ~= nil)
            row.done:SetShown(order ~= nil)
            if step then
                local parts = {}
                local tag = SpecTag(step)
                if tag then parts[1] = W.Hex(step.all and C_MUTED or C_GOLD) .. tag .. "|r" end
                -- (the level view says it in its headers, but for what the price caps leave out)
                if (ns.db.view ~= "level" or mode == "craft" or step.missed and step.level > result.level) and not worn then
                    parts[#parts + 1] = step.level <= result.level and L["Now"] or L["Level %d"]:format(step.level)
                end
                if ns.db.view ~= "slot" or mode == "craft" then parts[#parts + 1] = View.SLOT_NAME[step.group] or step.group end
                parts[#parts + 1] = SourceText(step.source, ns.db.view == "dungeon" and mode == "route")
                row.sub:SetText(table.concat(parts, "  ·  "))
                local gain = Gain(step)
                if ns.db.showScores then gain = ("%s  %s%.1f|r"):format(gain, W.Hex(C_MUTED), step.score) end
                local unscored = worn or step.fixed
                row.gain:SetText(unscored and "" or W.Hex(C_BOUND) .. gain .. "|r")
                row.chip:SetSize(row.gain:GetStringWidth() + 10, 16)
                row.chip:SetShown(not unscored)
                -- (the cost per point beside how long it lasts, which the line on its left is cut before)
                local lasts = (step.skipped and L["a better one at level %d"]:format(step.betterLevel) or Lasts(step))
                    .. (Provisional(step, result) and " *" or "")
                -- (a set's piece: its alternatives say more than "final set" does)
                local hint = listed and Hint(step, listed)
                if hint then lasts = step.source.type == "quest" and not step.fixed and (lasts .. "  ·  " .. hint) or hint end
                local perPoint = (ns.db.showPerPoint or step.missed) and PerPoint(step, true)
                row.lasts:SetText(perPoint and (perPoint .. "  ·  " .. lasts) or lasts)
            else
                row.sub:SetText(not order and L["Vetoed: never planned"]
                    or L["For %s"]:format(order.to) .. "  ·  " .. Others.State(order))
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
--   the goal, in a drop-down list (the cap, or a twink's level), below the
--     cap; and the specs, when Forever Leveling BiS has more than one spec line
--   how the list is grouped and which levels show; at its right end More
--     (the kit's Kit.MoreButton), how many of its line's filters aren't
--     their default after its name, and Reset, only while a filter isn't
--   More's line (ns.db.advancedOpen): the slots (in a pop-up), the best
--     quality, the heaviest armor type
-- A line longer than the bar wraps, its right-hand controls staying on its
-- first row. Only the filters that change what shows are there (Uses): with
-- Crafts the Professions chip, the specs and the levels; with another
-- character's route, already worked out, how it is grouped and the levels
-- (Crafts: the levels); with Vetoed none, and no bar.
-- The header's Filters button (the kit's Kit.FiltersButton) folds
-- the bar away (ns.db.filtersFolded), and has a dot while a filter isn't its
-- default.
local LINE, GAP, INSET, TOP = 26, 4, 8, 4

-- Each kind of source: the setting its chip switches, and the settings its
-- chevron's pop-up holds.
local KINDS = {
    { kind = "quest", key = "quests", own = { "worldQuests", "dungeonQuests", "questClass", "questProfession",
        "questRepeatable", "questRaid", "questRep", "questBelow" } },
    { kind = "dungeon", key = "dungeons", own = { "trash", "dungeonBelow", "worldDrops", "dungeonsOff" } },
    { kind = "craft", key = "crafting", own = { "craftBy", "craftLearnable", "craftSkillAhead", "craftObtainable" } },
    { kind = "vendor", key = "vendors", own = { "vendorOrdinary", "vendorLimited", "vendorReputation",
        "vendorBattleground", "vendorPvP" } },
    { kind = "auction", key = "auction", own = { "auctionLastScan", "auctionMaxAge", "auctionMaxPrice",
        "auctionPerLevel", "auctionPerPoint", "auctionPerUse", "auctionMissed", "auctionOnlyAlone", "auctionMinLast" } },
    { kind = "owned", key = "owned", own = { "ownedBags", "ownedBank" } },
}
local MORE = { "slotsOff", "maxQuality", "classArmor" }

-- The bar's filters: what its Reset puts back. Not how the list is grouped
-- (view), nor the goal and the specs: who the route is for, not a filter.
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

-- Whether the bar's `part` changes what shows now: "range", "view", "specs", "goal",
-- a kind of source (KINDS), or "more", its line.
local function Uses(part)
    if mode == "veto" then return false end
    if part == "range" then return true end
    if part == "view" then return mode == "route" end
    return not viewing and (mode == "route" or part == "craft" or part == "specs" or part == "goal")
end

-- The keys of the filters the bar has now: UI.FILTERS', or some of them.
local function BarFilters()
    local keys = {}
    local function Add(part, list)
        for _, key in ipairs(Uses(part) and list or {}) do keys[#keys + 1] = key end
    end
    Add("range", { "range" })
    for _, k in ipairs(KINDS) do
        Add(k.kind, { k.key })
        Add(k.kind, k.own)
    end
    Add("more", MORE)
    return keys
end

local function Rerun()
    UI.UpdateSettings()
    Core.Refresh(nil, "filter")
end

local Name = ns.Sources.Name

-- What each kind of source is read from: TiboHub's features, any of which will
-- do, and the addons that give them, as a text says them.
local SOURCE_NEEDS = {
    quest = { "quests.Rewarding", "dungeons.Journal", text = function()
        return L["%s (or %s, for dungeon quests)"]:format(Name("quests.Rewarding"), Name("dungeons.Journal"))
    end },
    dungeon = { "dungeons.Journal" },
    craft = { "crafting.Recipes" },
    vendor = { "vendors.Sellers" },
    auction = { "prices.Age" },
    owned = {},
}
local function Needed(needs) return needs.text and needs.text() or Name(needs[1]) end
local function There(needs)
    for _, feature in ipairs(needs) do
        if TiboHub.Has(feature) then return true end
    end
    return needs[1] == nil
end

-- Each chip's tooltip: its title, what it plans (a function for one that names
-- an addon, asked when shown), and a hint (the chevron's otherwise).
local TIPS = {
    quest = { L["Quest rewards"], L["Gear given by quests you haven't done, open to your faction, race and class. One reward is planned per quest."] },
    dungeon = { L["Dungeon loot"], function()
        return L["Gear dropped in dungeons, as %s lists it. A drop is never certain: these steps may take several runs."]:format(Name("dungeons.Journal"))
    end,
        L["The arrow at its right: this kind's own options."] .. " " .. L["Dungeon quests are under Quests."] },
    craft = { L["Crafted gear"], function()
        return L["Gear made with professions, as %s lists it."]:format(Name("crafting.Recipes"))
    end },
    vendor = { L["Vendor gear"], L["Gear sold by vendors friendly to your faction. A step names the vendor, its title and its zone."] },
    auction = { L["Auction house gear"], function()
        return L["Gear seen for sale at the auction house counts as a source, from the level the item asks for. It also brings in items no quest, dungeon, recipe or vendor gives (world drops). When an item has another source at the same level, that one shows, unless it is a craft whose materials cost more here. The price caps apply to crafts too, by what their materials cost."]
            .. "\n\n" .. L["What %s's scans last saw for sale. It is as fresh as your last scan there, not live: an item may be gone, or dearer."]:format(Name("prices.Age"))
    end },
    owned = { L["Gear you already have"], L["Gear in your bags or bank that beats what you wear is planned first: a step says where it is. Each copy is scored as it is, its random suffix included, and it stands in for the same item from any other source."] },
}

local function On(key) return function() return ns.db[key] end end

-- What each pop-up holds, built once on `F` (a W.Form): a kind of source's
-- own options, or More's slots. A row shows while it applies (`needs`).
local OPTIONS = {}

function OPTIONS.quest(F)
    local quest = { needs = On("quests") }
    F:Tick("worldQuests", L["Open world quests"], L["Quests done outside dungeons. Off: only dungeon quests count."], quest)
    F:Tick("dungeonQuests", L["Dungeon quests"], L["Quests done inside a dungeon, as %s lists them. Off: only quests of the open world count."]:format(Name("dungeons.Journal")), quest)
    F:Tick("questClass", L["Class quests"], L["Quests only your class can do."], quest)
    F:Tick("questProfession", L["Profession quests"], L["Quests that ask for a profession: counted when this character has it at the skill asked (as %s knows it). Off: never."]:format(Name("crafting.Professions")), quest)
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
    F:Tick("worldDrops", L["Open-world drops"], L["Gear that binds when picked up and only an elite, rare or boss out of dungeons drops, as %s lists it, from as many levels under the creature's as under a boss's. It counts with dungeon loot off too."]:format(Name("items.NpcDrops")))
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
    F:Tick("craftObtainable", L["only patterns you can get now"], L["A recipe to learn counts only when a trainer teaches it, a vendor of your faction sells its pattern, or %s's scans saw the pattern (as recently as the Auction chip's options ask, at any price). Patterns that only drop or come from quests are left out. Vendors are known with %s or a recent %s."]:format(Name("prices.Age"), Name("vendors.Sellers"), Name("crafting.RecipeSources")), learnable)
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
    F:Note(L["%sThis version of %s keeps its prices another way:|r items with a random suffix (\"of the Bear\") can't be told apart, and count as the plain item, without the suffix's stats."]:format(W.Hex(C_EMPTY), Name("prices.Variants")),
        { needs = function()
            local a = Core.auction
            return ns.db.auction and a and a.suffixes and a.suffixes.unreadable or false
        end })
    F:Tick("auctionLastScan", L["Only my last scan"], L["Only what your last scan saw. After a full scan, exactly what it listed; after a quick scan, what was for sale that day (%s keeps sightings by day, so an earlier scan the same day counts too). Scan right before planning and this is as close to live as it gets."]:format(Name("prices.Age")), auction)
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
    F:Tick("auctionMissed", L["Show what the caps leave out"], L["A group with the upgrades you could buy or craft that a price cap leaves out, at your level and, with Next 5 or All levels lit, in the next five levels, with what each score point costs, so you can tell whether one is worth it anyway."],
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
    local x = math.max(0, math.min(owner.barX or 0, BarWidth() - popup:GetWidth()))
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
-- its right end (the first rightmost); hidden controls take no room, nor
-- does a line with none shown. A
-- control of `left` that would run into `right`, or past the bar's edge,
-- starts a new row. Returns how many rows the line took.
local function PlaceLine(bar, row, left, right)
    local function Put(control, x, r)
        local y = -(TOP + (r - 1) * LINE + 11)
        control:ClearAllPoints()
        control:SetPoint("LEFT", bar, "TOPLEFT", x, y)
        control.barX, control.barY = x, y
    end
    local width = BarWidth()
    local x, any = width - INSET, false
    for _, list in ipairs({ left, right or {} }) do
        for _, control in ipairs(list) do any = any or control:IsShown() end
    end
    if not any then return 0 end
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
            if cx > INSET and cx + w > (r == row and stop or width - INSET) then
                r, cx = r + 1, INSET
            end
            Put(control, cx, r)
            cx = cx + w + GAP
        end
    end
    return r - row + 1
end

local function CreateBar()
    local bar = Kit.Card(frame, BarWidth(), 60)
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
    bar.goal = Kit.Dropdown(bar, 150, function()
        local items = { { 0, L["Level up"], Core.Twink() == nil } }
        for _, level in ipairs(Core.TWINKS) do
            if level >= UnitLevel("player") then
                items[#items + 1] = { level, L["Twink at %d (%d to %d)"]:format(level, level - 9, level), Core.Twink() == level }
            end
        end
        return items
    end, W.Safe(function(level)
        Core.SetTwink(level > 0 and level or nil)
        Rerun()
    end))
    bar.goal:SetHeight(20)
    W.Tip(bar.goal, L["Goal"], L["Level up: gear up to the cap with few swaps. Twink: this character stays at the last level of a battleground bracket, and the list is its final set there: for each slot the best the filters allow, also from a dungeon someone takes you through, with a profession you could still learn or seen at the auction house weeks ago, what you have already, and the best enchantment for each piece with its materials."],
        L["Each character has its own goal."])
    bar.lean = W.Segmented(bar, { { "damage", L["Damage"] }, { "balanced", L["Balanced"] }, { "stamina", L["Stamina"] } },
        Core.Lean, function(value) Core.SetLean(value) Rerun() end)
    bar.lean:Tip(L["What the set looks for"], L["Damage: the stat weights of the twink's level as they are, which are for leveling and count Stamina for little. Stamina: a point of it counts as much, beside your best attribute, as in a PvP build of your spec at the level cap. Balanced: half way."])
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
        Core.Defaults(BarFilters())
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
    local changed, folded = Changed(BarFilters()), ns.db.filtersFolded or mode == "veto"
    frame.filters:SetOpen(not folded, changed)
    if mode == "veto" then Kit.SetState(frame.filters, "disabled") end
    W.Tip(frame.filters, L["Filters"], L["Shows or hides the filters above the list. A blue dot: one of them isn't its default."],
        #lines < 2 and L["Add off specs in %s's settings to plan for them too, instead or as well."]:format(Name("scores.Spec")) or nil)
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
        local has = There(chip.needs)
        chip:SetAlpha(has and 1 or 0.35) -- (its addon is missing)
        local tip = TIPS[chip.kind]
        if has then
            W.Tip(chip, tip[1], type(tip[2]) == "function" and tip[2]() or tip[2], tip[3] or L["The arrow at its right: this kind's own options."])
        else
            W.Tip(chip, tip[1], L["%sNothing to plan from here:|r it needs %s, which isn't installed or enabled."]:format(W.Hex(C_EMPTY), Needed(chip.needs)),
                L["Settings' Addons section says what each addon gives."])
        end
        local applies = chip.popup.form:Any()
        chip.chevron:Paint(Differs(chip.own), not applies)
        W.Tip(chip.chevron, tip[1], L["This kind's own options. A blue dot: one of them isn't its default."])
        chip:SetShown(Uses(chip.kind))
        if not (applies and chip:IsShown()) then chip.popup:Close() end
    end
    local rows = PlaceLine(bar, 1, bar.sources)

    local several = #lines > 1 and Uses("specs")
    local twink = Core.Twink()
    bar.goal.text:SetText(twink and L["Twink at %d"]:format(twink) or L["Level up"])
    bar.goal:SetShown(Uses("goal") and UnitLevel("player") <= Core.TWINKS[#Core.TWINKS])
    local leans = false
    for _, line in ipairs(lines) do leans = leans or ns.Twink.CanLean(line) end
    bar.lean:Update()
    bar.lean:SetShown(twink ~= nil and bar.goal:IsShown() and leans)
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
                L["The specs are the lines set up in %s."]:format(Name("scores.Spec")))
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
    local controls = { bar.goal, bar.lean }
    if several then
        for i = 1, #lines do controls[#controls + 1] = bar.specs[i] end
        controls[#controls + 1] = bar.multi
        if ns.db.multiSpec then controls[#controls + 1] = bar.mix end
    end
    rows = rows + PlaceLine(bar, rows + 1, controls)

    bar.view:Update()
    bar.view:SetShown(Uses("view"))
    bar.range:Update()
    bar.reset:SetShown(changed > 0)
    bar.more:SetOpen(ns.db.advancedOpen, Changed(MORE))
    bar.more:SetShown(Uses("more"))
    rows = rows + PlaceLine(bar, rows + 1, { bar.view, bar.range }, { bar.more, bar.reset })

    local more = ns.db.advancedOpen and Uses("more")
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
-- pop-up with each item the route buys at the auction house or crafts (when
-- its materials are known) at the character's level now, ticked, then the
-- auction house's Left out by price (when shown; not crafts), unticked. Make
-- list replaces the auction addon's list "TiboGearRoute: <character>" with
-- the ticked ones, each by its exact name: a craft by its materials, the
-- crafts' added up, but those vendors sell, which the pop-up then names. With another
-- character's route showing, all of it is that one's. For a twink's final set:
-- all it buys and crafts, whatever the level, and its enchants (materials, or
-- the kit to buy), less the materials this character holds. With Crafts showing it
-- is for what that list has (CraftItems) instead, less the materials this
-- character holds; with Vetoed there is no Buy. Not tested in game.
local SHOP_WIDTH = 340
-- [key] = true|false: ticked or unticked by the player, until /reload or
-- another character's route shows
local chosen = {}

-- Whether shopping list item `item` is ticked: as the player left it, else
-- the route's are and those left out by price or for a later level aren't.
local function Ticked(item)
    if chosen[item.key] ~= nil then return chosen[item.key] end
    return not item.missed and not item.later
end

-- The name of the account's other character that crafts source `s`, or nil.
local function OtherCrafter(s)
    return s.by and not ns.Sources.IsMe(s.by) and s.by:match("^[^-]+") or nil
end

-- Who crafts source `s`.
local function CrafterText(s)
    local other = OtherCrafter(s)
    if other then return L["%s crafts it"]:format(other) end
    return (s.by or s.profession) and L["you craft it"] or L["to have crafted"]
end

-- What the crafts' list has: the crafts among route `steps`, whoever makes
-- them, in the level range picked, as steps; then, unless it is another
-- character's route, what this one is to craft for the others (Others.Orders).
local function CraftsShown(steps, level)
    local mine = {}
    for _, s in ipairs(steps) do
        if s.source.type == "craft" and View.InRange(s.level, ns.db.range, level) then mine[#mine + 1] = s end
    end
    return mine, not viewing and Others.Orders() or {}
end

-- The same as Shopping.Items for the crafts' list, but what is made already:
-- { { key, id, suffix, price, craft (what says its recipe),
--     text (whose it is or who crafts it), later (the level it is for, above the character's) }, ... }.
local function CraftItems()
    local result = Shown()
    local items, seen, unknown = {}, {}, {}
    local function Add(item)
        if seen[item.key] then return end
        seen[item.key] = true
        if ns.Sources.Materials(item.craft.recipe) then
            items[#items + 1] = item
        else
            unknown[#unknown + 1] = (ItemName(item.id))
        end
    end
    local mine, orders = CraftsShown(result and result.steps or {}, result and result.level or 0)
    for _, s in ipairs(mine) do
        local later = not result.twink and s.level > result.level and s.level or nil
        Add({ key = "craft:" .. s.id, id = s.id, suffix = s.suffix, price = s.source.price, craft = s.source, later = later,
            text = (later and L["Level %d"]:format(later) .. "  ·  " or "") .. CrafterText(s.source) })
    end
    for _, order in ipairs(orders) do
        if not order.made then
            Add({ key = "craft:" .. order.to .. ":" .. order.id, id = order.id, craft = order, text = L["For %s"]:format(order.to) })
        end
    end
    return items, unknown
end

local function ShopTicked(shop)
    local n = 0
    for _, item in ipairs(shop.items) do
        if Ticked(item) then n = n + 1 end
    end
    return n
end

-- Shopping.Items of the route that shows.
local function ItemsShown() return Shopping.Items(Shown()) end

local FillShop

local function MakeList(shop)
    local wanted, unknown, crafts, vendor = {}, {}, {}, {}
    for _, item in ipairs(shop.items) do
        if item.craft then
            if Ticked(item) then crafts[#crafts + 1] = item end
        elseif Ticked(item) then
            local name = Shopping.SearchName(item.id, item.suffix)
            if name then
                wanted[#wanted + 1] = { name = name, count = item.count }
            else
                unknown[#unknown + 1] = (ItemName(item.id))
            end
        end
    end
    for _, m in ipairs(Shopping.Materials(crafts, mode == "craft" or Shown().twink ~= nil)) do
        local text = ("%dx %s"):format(m.short, m.name or ItemName(m.id))
        if m.short <= 0 then
            -- (all here)
        elseif m.vendor then
            vendor[#vendor + 1] = text
        elseif m.name then
            wanted[#wanted + 1] = { name = m.name, count = m.short }
        else
            unknown[#unknown + 1] = text
        end
    end
    local said = {}
    if wanted[1] then
        local list = Shopping.MakeList(viewing or UnitName("player") or "?", wanted)
        said[1] = L["List \"%s\" made: search it from the auction house's Shopping tab."]:format(list)
    end
    if vendor[1] then said[#said + 1] = L["Vendors sell, not in the list: %s."]:format(table.concat(vendor, ", ")) end
    if unknown[1] then
        said[#said + 1] = L["Left out, the name isn't loaded yet (try again): %s."]:format(table.concat(unknown, ", "))
    end
    shop.said = said[1] and table.concat(said, "\n") or L["You hold all the materials already."]
    FillShop(shop)
end

-- Fills the pop-up from the route, or the crafts' list, as it is now.
function FillShop(shop)
    local unknown
    shop.items, unknown = (mode == "craft" and CraftItems or ItemsShown)()
    local y = 6
    local missed = shop.items[#shop.items] and shop.items[#shop.items].missed
    local note
    if mode == "craft" then
        note = shop.items[1] and L["What this list has to craft. Tick what you want to make: the shopping list has its materials, less what you hold."]
            or not unknown[1] and L["Nothing left to craft in this list."] or nil
    elseif Shown() and Shown().twink then
        note = shop.items[1] and L["What the final set buys or crafts, and its enchantments. Untick what you don't want: the shopping list has the materials, less what you hold."]
            or not unknown[1] and L["The final set has nothing to buy or craft."] or nil
    else
        note = missed and L["What the route buys at the auction house or crafts at the character's level, ticked, and what a price cap leaves out, unticked."]
            or shop.items[1] and L["What the route buys at the auction house or crafts at the character's level. Untick what you don't want."]
            or not unknown[1] and L["The route has nothing to buy or craft at the character's level."] or nil
    end
    if unknown[1] then
        note = (note and note .. "\n" or "")
            .. L["To craft, but the crafting addon doesn't say their materials: %s."]:format(table.concat(unknown, ", "))
    end
    shop.note:SetText(note)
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
        local name = item.name or ItemName(item.id, item.suffix)
        if item.count then name = ("%dx %s"):format(item.count, name) end
        -- (one left out by price: its price in the colour of a warning)
        local price = item.price and Money(item.price * (item.count or 1))
        if item.craft and item.enchant then
            price = L["for %s"]:format((ItemName(item.step.id, item.step.suffix))) .. (price and ("  ·  " .. price) or "")
        elseif item.craft then price = (item.text or CrafterText(item.craft)) .. (price and ("  ·  " .. price) or "") end
        tick.label:SetText(("%s  %s%s|r"):format(name, W.Hex(item.missed and C_EMPTY or C_MUTED), price))
        W.Tip(tick, name, item.text or item.enchant and EnchantText(item.enchant) or item.craft and SourceText(item.craft)
            or AuctionText(item.price, AgeNow(item.age)) .. (item.missed and ("\n" .. L["Left out by price"]) or ""))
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
    -- (what Make list did, until the pop-up opens again)
    shop.result:SetText(shop.said or "")
    if shop.said then
        shop.result:SetPoint("TOPLEFT", 10, -(y + 4))
        y = y + (shop.result:GetStringHeight() or 12) + 10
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
    shop.result = W.Text(shop.content, "small")
    shop.result:SetWidth(SHOP_WIDTH - 38)
    shop.result:SetJustifyH("LEFT")
    shop.result:SetWordWrap(true)
    shop.make = W.Button(shop.content, L["Make list"], nil, 22, function() MakeList(shop) end)
    shop.make.kind = "primary"
    W.Tip(shop.make, L["Make list"], L["Replaces the auction addon's shopping list \"TiboGearRoute: <character>\" with the ticked items, a craft by its materials. Search it from the auction house's Shopping tab."])
    return shop
end

local function ToggleShop()
    local owner = frame.shop
    if not owner.popup then owner.popup = MakeShop() end
    if owner.popup:IsShown() then
        owner.popup:Close()
    else
        owner.popup.said = nil
        FillShop(owner.popup)
        owner.popup:Open("BOTTOMRIGHT", owner, "TOPRIGHT", 0, 4)
    end
end

---------------------------------------------------------------- the window

local function Count(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

local function Create()
    -- (ns.db.window: where the window was left, { point, relativePoint, x, y },
    -- as this addon kept it before the kit did)
    if ns.db.window ~= nil then
        Kit.AdoptPlace("TiboGearRouteFrame", ns.db.window)
        ns.db.window = nil
    end
    -- (the kit's window: movable, closed by Esc, fitted to the screen, opens
    -- where it was left, fades in when it opens; resized with its grip, the
    -- size kept, and drawn again at each size: the list follows the height
    -- by its anchors, its rows, the bar's lines and the status line the width)
    frame = Kit.Shell("TiboGearRouteFrame", { width = WIDTH, height = HEIGHT, title = "TiboGearRoute",
        icon = W.ICON, strata = "HIGH", status = true, place = { "TOP", "TOP", -150, -120 },
        onClose = W.Safe(function() frame:Hide() end),
        resize = { minWidth = MIN_WIDTH, minHeight = MIN_HEIGHT, maxWidth = MAX_SIZE, maxHeight = MAX_SIZE,
            onResize = W.Safe(function() UI.Update() end) } })
    Kit.Tour(frame, function() return ns.TourSteps(frame) end)

    frame.subtitle = W.Text(frame, "small")
    frame.subtitle:SetPoint("LEFT", frame.title, "RIGHT", 10, -1)
    local settings = W.Button(frame, L["Settings"], nil, 24, function() ns.Settings.Toggle() end)
    settings:SetPoint("RIGHT", frame.close, "LEFT", -6, 0)
    W.Tip(settings, L["Settings"], L["How eagerly to swap and how far to plan, what the list shows, the addons the route is read from, and how big every Tibo window is and its theme."],
        L["The filters are on the bar above the list."])
    frame.settings = settings
    local filters = Kit.FiltersButton(frame, L["Filters"], W.Safe(function()
        ns.db.filtersFolded = not ns.db.filtersFolded
        UpdateBar()
    end))
    filters:SetPoint("RIGHT", settings, "LEFT", -4, 0)
    frame.filters = filters
    frame.what = Kit.Dropdown(frame, 88, function()
        local n, orders = Count(Core.Vetoed()), #Others.Orders()
        return { { "route", L["Route"], mode == "route" },
            { "veto", n > 0 and L["Vetoed (%d)"]:format(n) or L["Vetoed"], mode == "veto" },
            { "craft", orders > 0 and L["Crafts (%d for others)"]:format(orders) or L["Crafts"], mode == "craft" } }
    end, W.Safe(UI.List))
    frame.what:SetHeight(24)
    frame.what:SetPoint("RIGHT", filters, "LEFT", -4, 0)
    W.Tip(frame.what, L["What shows"], L["The route; the items you vetoed, to accept them again; or what to craft: for this character, whoever makes it, and by this character for your others."],
        L["Veto an item with the cross at its right."])
    frame.who = Kit.Dropdown(frame, 104, function()
        local me = UnitName("player")
        local items = { { "", me, not viewing } }
        for _, name in ipairs(Others.Names()) do items[#items + 1] = { name, name, viewing == name } end
        return items
    end, W.Safe(function(name)
        UI.View(name ~= "" and name or nil)
    end))
    frame.who:SetHeight(24)
    frame.who:SetPoint("RIGHT", frame.what, "LEFT", -4, 0)
    frame.subtitle:SetPoint("RIGHT", frame.what, "LEFT", -8, -1) -- (cut, not run under the buttons)
    W.Tip(frame.who, L["Whose route"], L["Looks at what another of your characters needs, from this one: its route as it was last worked out there, with what it buys and who crafts what. Buy then makes its shopping list. Open /tgr once on each character for its route to show."])
    Kit.TitleBefore(frame.title, frame.what)

    CreateBar()

    -- (placed under the bar, or under the header with the bar folded away:
    -- UpdateBar)
    frame.list = Kit.Scroll(frame, ROW * 2)
    frame.list:SetPoint("TOPLEFT", frame.bar, "BOTTOMLEFT", 0, -8)
    frame.list:SetPoint("BOTTOMRIGHT", -(PAD + 10), 34)
    frame.list.content:SetWidth(ListWidth())
    frame.rows = rows -- (for Tour.lua)
    -- (a pop-up of the bar goes with the window)
    frame:HookScript("OnHide", W.Safe(W.ClosePopup))

    frame.message = W.Text(frame, "header")
    frame.message:SetPoint("CENTER", frame.list, "CENTER")
    frame.message:SetWidth(ListWidth() - 60)
    frame.message:SetJustifyH("LEFT")
    frame.message:SetWordWrap(true)
    frame.message:SetTextColor(C_MUTED[1], C_MUTED[2], C_MUTED[3])

    -- (the kit's status bar: the state on the left, Buy and Undo veto on
    -- the right: UI.Update places them)
    frame.note = frame.statusLine
    frame.shop = W.Button(frame, L["Buy"], nil, 18, ToggleShop)
    frame.shop:SetPoint("BOTTOMRIGHT", -GRIP, 5)
    W.Tip(frame.shop, L["Shopping list"], L["A shopping list for the auction addon with what the route buys at the auction house at the character's level and the materials of what it crafts; with Crafts showing, with the materials of the crafts you pick there. Untick what you don't want, then Make list."])
    frame.undo = W.Button(frame, L["Undo veto"], nil, 18, function()
        if undo then Accept(undo) end
    end)
    frame.undo:SetPoint("BOTTOMRIGHT", -GRIP, 5)
end

-- Opens the window: the route is shown, worked out again if something it
-- reads changed since (Core.Open). (Its drawing timed apart for the dump: Measure.lua)
local DrawOpened = ns.Measure.Timed("UI.Update on opening", function() UI.Update() end)
local function Open()
    frame:Show()
    Core.Open()
    DrawOpened()
end

-- "less than 1 h ago", "5 h ago", "3 days ago".
local function Ago(at)
    local hours = math.max(0, math.floor((time() - at) / 3600))
    if hours == 0 then return L["less than 1 h ago"] end
    return hours < 48 and L["%d h ago"]:format(hours) or L["%d days ago"]:format(math.floor(hours / 24))
end
UI.Ago = Ago

-- The crafts' list: CraftsShown's, as lines for Draw.
local function CraftLines(steps, result)
    local crafts, orders = CraftsShown(steps, result and result.level or 0)
    local mine, others, lines = {}, {}, {}
    for i, s in ipairs(crafts) do mine[i] = { step = s } end
    for i, order in ipairs(orders) do others[i] = { order = order } end
    for _, group in ipairs({ { "craftMine", L["For %s"]:format(viewing or UnitName("player")), mine },
        { "craftOthers", L["For your other characters"], others } }) do
        local key, rows = group[1], group[3]
        if rows[1] then
            local folded = ns.db.folded[key] and true or false
            lines[#lines + 1] = { header = true, key = key, title = group[2], count = #rows, folded = folded, source = "craft" }
            for _, row in ipairs(folded and {} or rows) do lines[#lines + 1] = row end
        end
    end
    return lines
end

-- "Level 20 to 60", or a twink's goal: what route `result` is for.
local function Span(result)
    return result.twink and L["Twink at %d"]:format(result.twink) or L["Level %d to %d"]:format(result.level, result.maxLevel)
end

-- Shows list `picked` (mode's values).
function UI.List(picked)
    if picked == mode then return end
    mode = picked
    if frame.shop.popup then frame.shop.popup.said = nil end -- (it was of the other list)
    UI.View(picked ~= "veto" and viewing or nil) -- (what is vetoed is this character's)
end

-- Shows character `name`'s route (nil: this one's).
function UI.View(name)
    if name ~= viewing then chosen = {} end
    if name and mode == "veto" then mode = "route" end
    viewing = name
    UI.Update()
end

function UI.Update()
    ns.AuctionTab.Update()
    if not (frame and frame:IsShown()) then return end
    local began = debugprofilestop()
    UpdateBar()
    -- (while it works, the last route stays up)
    local result = Shown()
    local steps = result and result.steps or {}
    local vetoes = Core.Vetoed()
    frame.what.text:SetText(mode == "veto" and L["Vetoed"] or mode == "craft" and L["Crafts"] or L["Route"])
    frame.undo:SetShown(undo ~= nil and vetoes[undo] == true)
    local canShop = ns.Market.Has("shoppingList")
    frame.shop:SetShown(canShop and mode ~= "veto" and not (viewing and not result))
    -- (the level range gives its room to the characters' list)
    frame.who:SetShown(Others.Names()[1] ~= nil)
    frame.who.text:SetText(viewing or UnitName("player"))
    frame.subtitle:SetShown(not frame.who:IsShown())
    Kit.TitleBefore(frame.title, frame.who:IsShown() and frame.who or frame.what)
    -- (an open pop-up follows the route, worked out again in the background)
    local shop = frame.shop.popup
    if shop and shop:IsShown() then
        if frame.shop:IsShown() then FillShop(shop) else shop:Close() end
    end
    -- (Buy, Undo veto, then the kit's notice of missing addons,
    -- from the status bar's right end: the line stops 8 before them)
    local missing = MissingCount()
    frame.statusNotice:SetText(missing == 0 and "" or missing == 1 and L["1 addon missing"]
        or L["%d addons missing"]:format(missing))
    local right = GRIP
    for _, button in ipairs({ frame.shop, frame.undo }) do
        if button:IsShown() then
            button:ClearAllPoints()
            button:SetPoint("BOTTOMRIGHT", -right, 5)
            right = right + button:GetWidth() + 4
        end
    end
    right = right > GRIP and right + 4 or GRIP
    frame.statusNotice:ClearAllPoints()
    frame.statusNotice:SetPoint("BOTTOMRIGHT", -right, 9)
    if missing > 0 then right = right + (frame.statusNotice:GetStringWidth() or 0) + 8 end
    -- (its right end anchored, which the window's width then follows, and
    -- not its width, which the kit sets back to the window's less 64
    -- when the window's width changes; the anchors winning: not tested in game)
    frame.note:SetPoint("BOTTOMRIGHT", -math.max(32, right), 9)
    frame.message:SetWidth(ListWidth() - 60)
    frame.subtitle:SetText(result and Span(result) or "")

    local lines, shown, message = {}, 0, ""
    if mode == "veto" then
        local ids = {}
        for id in pairs(vetoes) do ids[#ids + 1] = id end
        table.sort(ids, function(a, b) return ItemName(KeyParts(a)) < ItemName(KeyParts(b)) end)
        if ids[1] then lines[1] = { header = true, title = L["Vetoed items"], count = #ids } end
        for _, id in ipairs(ids) do lines[#lines + 1] = { vetoed = id } end
        message = ids[1] and "" or L["No vetoed items.\n\nVeto an item of the route with the cross at its right."]
    elseif viewing and not result then
        message = L["%s has no route kept yet.\n\nLog in with that character and open /tgr once: from then on its route shows here."]:format(viewing)
    elseif mode == "craft" then
        lines = CraftLines(steps, result)
        message = lines[1] and "" or L["Nothing to craft in the levels picked on the bar."]
    elseif viewing then
        lines, shown = View.Lines(steps, { view = ns.db.view, range = ns.db.range, level = result.level,
            folded = ns.db.folded, open = open })
        message = shown == 0 and L["Nothing to get for %s."]:format(viewing) or ""
    elseif Core.status == "missing" then
        message = MissingText()
        if message == "" then message = L["Pick a spec in %s: the route is worked out for it."]:format(Name("scores.Spec")) end
    elseif Core.status == "error" then
        message = L["Something went wrong:\n%s"]:format(tostring(Core.error))
    elseif not result then
        message = L["Working out the route...\n%s"]:format(Core.progressShown or "")
    else
        local dungeons = {}
        for _, d in ipairs(ns.Sources.DungeonList()) do dungeons[d.name] = d.level end
        local skipped = ns.db.showSkipped and result.skipped or nil
        lines, shown = View.Lines(steps, { view = ns.db.view, range = ns.db.range, level = result.level,
            folded = ns.db.folded, open = open, dungeons = dungeons, missed = result.missed, skipped = skipped })
        if lines[1] then
            message = ""
        elseif #steps == 0 then
            message = result.loading == 0 and (result.twink and L["Nothing found for the set from the sources lit on the bar."]
                or L["Nothing to change: what you wear lasts."]) or ""
        elseif shown == 0 then
            message = ns.db.range == "now" and L["Nothing to get at your level."] or L["Nothing to get in the next 5 levels."]
        end
    end
    frame.message:SetText(message)
    Draw(lines)

    -- The state, always: still working, still loading (the list may change), or complete.
    local note = ""
    if viewing and not result then
        note = W.Hex(C_GOLD) .. viewing .. "|r"
    elseif viewing then
        note = table.concat({ W.Hex(C_GOLD) .. viewing .. "|r", Span(result),
            L["route worked out %s"]:format(Ago(result.at)),
            table.concat(result.specs or {}, " + ") }, "  ·  ")
    elseif result and Core.progressShown then
        note = Core.progressShown
    elseif result and Core.status == "working" then
        note = L["Working out the route again..."]
    elseif result and not result.complete then
        note = L["Loading %d items, the route may change..."]:format(result.loading)
    elseif result then
        local late, yours = false, 0
        for _, step in ipairs(steps) do
            late = late or Provisional(step, result)
            if step.source.type == "owned" then yours = yours + 1 end
        end
        local count = #steps == 1 and L["1 step"] or L["%d steps"]:format(#steps)
        if result.twink then count = L["you have %d of %d pieces"]:format(yours, #steps) end
        if shown < #steps and mode == "route" then count = L["%s, %d shown"]:format(count, shown) end
        local specs = table.concat(result.specs, " + ")
        if result.average then specs = L["Average: %s"]:format(specs) end
        local parts = { W.Hex(C_BOUND) .. L["Complete"] .. "|r", specs, count }
        if late then parts[#parts + 1] = L["* stat weights change after level %d"]:format(result.weightsTo) end
        note = table.concat(parts, "  ·  ")
    end
    frame.note:SetText(note)
    if Core.timing then Core.timing.draw = debugprofilestop() - began end -- (ms, for the dump)
end
UI.Update = ns.Measure.Timed("UI.Update", UI.Update)

-- The job's progress line alone (Core.progress), without redrawing the list.
function UI.Progress()
    ns.AuctionTab.Progress()
    if viewing or not (frame and frame:IsShown()) then return end
    if Core.status == "missing" or Core.status == "error" then
        UI.Update()
    elseif Core.result then
        frame.note:SetText(Core.progressShown or L["Working out the route again..."])
    elseif mode == "route" then
        frame.message:SetText(L["Working out the route...\n%s"]:format(Core.progressShown or ""))
    end
end

-- The settings changed elsewhere (or the spec lines did): the bar and the
-- settings panel follow.
function UI.UpdateSettings()
    if frame and frame:IsShown() then UpdateBar() end
    ns.Settings.Update()
end

-- Whether something of the route shows: the window, or the auction house's
-- tab (AuctionTab.lua). The route follows what changes while it does.
function UI.IsShown()
    return frame ~= nil and frame:IsShown() or ns.AuctionTab.IsShown()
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
        Core.Dump(true)
        local d = ns.db.debug
        print(("TiboGearRoute: %s | scores API %s | catalog items %s | with a source %d | wearable %d | loading %d | set aside %d | missing %d | steps %d")
            :format(tostring(d.status), tostring(d.scoresApi), tostring(d.catalogItems), d.itemsWithSource, d.wearable,
                d.loading, d.setAside, d.missing, #d.route))
        print("TiboGearRoute: " .. ns.Sources.FullScanText())
        print("TiboGearRoute: the full dump is saved on /reload (SavedVariables/TiboGearRoute.lua).")
    elseif msg:match("^%s*reset") then
        if not shown then UI.Toggle() end
        Core.Reset()
    elseif msg:match("^%s*refresh") then
        if not shown then UI.Toggle() end
        Core.Refresh(true, "refresh command")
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
    if queued or not UI.IsShown() then return end
    queued = true
    C_Timer.After(1, W.Safe(function()
        queued = false
        if UI.IsShown() then
            UI.UpdateSettings() -- (the spec lines may have changed)
            Core.Changed()
        end
    end))
end

-- While the window is open, follow the price addon's new prices (a scan): the
-- auction house steps change. It may tell many times in a row during a scan,
-- so the route is worked out again once it has been quiet for PRICES_QUIET
-- seconds; closed, it is worked out again on its next opening. Not tested in
-- game.
local PRICES_QUIET = 3
local pricesAt, pricesQueued = 0, false
local function PricesWait()
    local left = PRICES_QUIET - (GetTime() - pricesAt)
    if left > 0 then
        C_Timer.After(left, W.Safe(PricesWait))
        return
    end
    pricesQueued = false
    if UI.IsShown() then Core.Refresh(nil, "prices changed") else Core.Stale("prices changed") end
end
local function PricesChanged()
    pricesAt = GetTime()
    ns.Sources.ForgetPrices()
    if not UI.IsShown() then Core.Stale("prices changed") return end
    if pricesQueued then return end
    pricesQueued = true
    C_Timer.After(PRICES_QUIET, W.Safe(PricesWait))
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("QUEST_TURNED_IN")
local tells = true -- (the client has both events)
for _, event in ipairs({ "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED" }) do
    tells = pcall(events.RegisterEvent, events, event) and tells
end
if tells then ns.Sources.AtAuctionHouse(false) end
W.On(events, "OnEvent", function(_, event)
    if event == "AUCTION_HOUSE_SHOW" or event == "AUCTION_HOUSE_CLOSED" then
        auctionOpen = event == "AUCTION_HOUSE_SHOW"
        ns.Sources.AtAuctionHouse(auctionOpen)
    elseif event == "PLAYER_LOGIN" then
        TiboHub.Scores.OnChanged(Changed)
        TiboHub.Prices.OnChanged(addonName, PricesChanged)
        ns.Sources.WatchFullScans(PricesChanged)
    elseif UI.IsShown() then
        -- (a quest turned in: its rewards are no longer a source)
        Core.Refresh(nil, "quest turned in")
    else
        Core.Stale("quest turned in")
    end
end)
