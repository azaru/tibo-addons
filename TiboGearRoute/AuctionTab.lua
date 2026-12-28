local addonName, ns = ...

-- A tab of this addon's in the auction house's window, "Route", beside the
-- game's (TiboHub.AuctionTabs: while some addon has loaded the library that
-- adds them; without it there is no tab, and the window's Buy is as ever).
-- Two views (ns.db.auctionTabView):
--   "route"  what the route buys there at the character's level: the gear,
--            what a price cap leaves out (unticked, its price in red), and
--            the materials of what it crafts, less what the logged-in
--            character holds; this character's, or another one's kept route
--   "value"  on the left the best offer of each slot over what is worn and
--            owned (Core.result.offers, Route.Offers), by gain for its
--            price, gold per point or gain (ns.db.auctionTabOrder), up to a
--            price (ns.db.auctionTabMaxPrice) and from a gain
--            (ns.db.auctionTabMinGain) of its own, that don't change the
--            route; on the right every offer of the slot picked: a click on
--            one puts it in the first one's place, another click takes it
--            out. With a budget for it all (ns.db.auctionTabBudget), only
--            the best to buy with it is listed (Route.Spend), around what
--            the player put in or unticked (that stays, unticked)
-- Under either: what the ticked lines cost, Make list (the auction addon's
-- shopping list, Shopping.lua) and Search (they are searched in its window).
-- The player buys: nothing here does.
-- The tab is made the first time the auction house opens in a session (the
-- library can't take one away: the setting's off waits for a /reload).
-- Not tested in game: the panel's place in the game's window (its title
-- above, its portrait at the top left, its gold at the bottom), and whether
-- picking a tab the library adds taints the bags' item use, as another addon
-- that uses it says in its comments.
-- License: GPL-3.0-or-later.

local Tab = {}
ns.AuctionTab = Tab

local Core, W, View, Others, Shopping, UI, L = ns.Core, ns.W, ns.View, ns.Others, ns.Shopping, ns.UI, ns.L
local Kit = TiboKit
local Money, ItemName = W.Money, Shopping.ItemName
local Name = ns.Sources.Name
local C_GOLD, C_MUTED, C_BOUND, C_EMPTY, C_WHITE = Kit.C_GOLD, Kit.C_MUTED, Kit.C_BOUND, Kit.C_EMPTY, Kit.C_WHITE

local PAD, ROW, HEADER = 12, 38, 24
local PORTRAIT = 62  -- the first line starts right of the game's portrait
local TOP, FOOT = 64, 44 -- the lists' room, from the panel's top and bottom...
local LINE = 26      -- ...less the "value" view's second line of settings
local FIELD = 280    -- a setting's width there
local BAR = 10       -- a list's scroll bar

local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local Icon = (C_Item and C_Item.GetItemIconByID) or GetItemIcon

local panel
local viewing      -- the other character whose route shows, nil: this one's
local ticks = {}   -- line key -> true|false: ticked or unticked by the player, until /reload or another character shows
local picked = {}  -- slot group -> key of the offer the player put first
local slot         -- the slot group whose offers show on the right
local said         -- what the last button did, until something else changes
local lines = {}   -- the lines that can be bought, as drawn last: Line's shape

function Tab.IsShown()
    return panel ~= nil and panel:IsVisible() and true or false
end

Core.WantsOffers = function()
    return Tab.IsShown() and ns.db.auctionTabView == "value"
end

---------------------------------------------------------------- what is listed

-- A line of a list: { key (its tick's), id, suffix, sub, right, under (texts:
-- under the name, at the right, under that), price (copper, all of it; nil:
-- not known), count (how many to buy; nil: one, no quantity), off (starts
-- unticked), lit (drawn as the one picked), pick (a function: what a click
-- does, instead of the tick), noTick, step, tip ({ text, colour } lines of
-- its tooltip) }. Or { header = text, count } or { note = text }.

local function Ticked(line)
    if ticks[line.key] ~= nil then return ticks[line.key] end
    return not line.off
end

local function Key(o)
    return o.suffix and (o.id .. ":" .. o.suffix) or tostring(o.id)
end

local function Coloured(c, text)
    return W.Hex(c) .. text .. "|r"
end

-- The other character the view is for, or nil: the offers are always this one's.
local function Other()
    return ns.db.auctionTabView ~= "value" and viewing or nil
end

-- The route that shows, or nil and why there is none.
local function RouteShown()
    local other = Other()
    if other then
        local route = Others.Route(other)
        return route, not route and L["%s has no route kept yet.\n\nLog in with that character and open /tgr once: from then on its route shows here."]:format(other) or nil
    end
    if Core.status == "missing" then
        local text = UI.MissingText()
        return nil, text ~= "" and text or L["Pick a spec in %s: the route is worked out for it."]:format(Name("scores.Spec"))
    elseif Core.status == "error" then
        return nil, L["Something went wrong:\n%s"]:format(tostring(Core.error))
    elseif not Core.result then
        return nil, L["Working out the route...\n%s"]:format(Core.progressShown or "")
    end
    return Core.result
end

-- The "route" view's lines from `route`, and what to say without any.
local function RouteLines(route)
    local items, unknown = Shopping.Items(route)
    local gear, crafts, out = {}, {}, {}
    -- (a kept route's ages are as of then)
    local later = viewing and math.max(0, math.floor((time() - route.at) / 86400)) or 0
    for _, item in ipairs(items) do
        if item.craft then
            crafts[#crafts + 1] = item
        else
            local step, seen = item.step, Shopping.AuctionText(item.price, item.age + later)
            gear[#gear + 1] = { key = "gear:" .. Key(item), id = item.id, suffix = item.suffix, step = step,
                count = item.count, price = item.price * (item.count or 1), off = item.missed, search = true,
                sub = (View.SLOT_NAME[step.group] or step.group) .. "  ·  " .. UI.Lasts(step),
                right = Coloured(C_BOUND, item.enchant and ("%+.1f"):format(item.enchant.score) or UI.Gain(step)), under = item.missed and Coloured(C_EMPTY, seen) or seen,
                tip = { item.missed and { L["TiboGearRoute: left out by your price caps"], C_EMPTY } or nil } }
        end
    end
    local needs, vendor = {}, {}
    for _, m in ipairs(Shopping.Materials(crafts, true)) do
        if m.short > 0 and m.vendor then
            vendor[#vendor + 1] = ("%dx %s"):format(m.short, m.name or (ItemName(m.id)))
        elseif m.short > 0 then
            local price, age = ns.Sources.Auction(m.id)
            needs[#needs + 1] = { key = "material:" .. m.id, id = m.id, count = m.short, search = true,
                price = price and price * m.short, sub = L["you have %d of %d"]:format(m.count - m.short, m.count),
                right = L["%d to buy"]:format(m.short),
                under = price and Shopping.AuctionText(price * m.short, age) or L["no price seen"], tip = {} }
        end
    end
    for _, group in ipairs({ { L["Gear"], gear }, { L["Materials"], needs } }) do
        if group[2][1] then
            out[#out + 1] = { header = group[1], count = #group[2] }
            for _, line in ipairs(group[2]) do out[#out + 1] = line end
        end
    end
    if vendor[1] then out[#out + 1] = { note = L["Vendors sell, not in the list: %s."]:format(table.concat(vendor, ", ")) } end
    if unknown[1] then
        out[#out + 1] = { note = L["To craft, but the crafting addon doesn't say their materials: %s."]:format(table.concat(unknown, ", ")) }
    end
    if not viewing and not ns.db.auction then
        out[#out + 1] = { note = L["The auction house isn't one of the route's sources: turn on the Auction chip in its window (Open route) for it to buy gear here."] }
    end
    return out, not out[1] and (crafts[1] and L["You hold all the materials already."]
        or L["The route has nothing to buy or craft at the character's level."]) or nil
end

-- What puts an offer first, the higher the sooner, by ns.db.auctionTabOrder.
local ORDER = {
    value = function(o) return o.value end,
    cheap = function(o) return -o.source.price / o.gain end,
    gain = function(o) return o.gain end,
}

-- The offers of each slot group within the view's own price and gain, the
-- groups and their offers best first by its order: { { group, list, best (what
-- the player put in, else the budget's, else the first) }, ... }, and how
-- many slots the budget leaves out, not in the list.
local spent -- the last budget's answer and what it was worked out from: { offers, asked, plan }
local function Offers()
    local db, out, missed = ns.db, {}, 0
    local cap, least, budget = db.auctionTabMaxPrice * 10000, db.auctionTabMinGain / 100, db.auctionTabBudget * 10000
    -- (what the whole budget can't buy is no offer: it would show as its slot's best)
    if budget > 0 and (cap == 0 or budget < cap) then cap = budget end
    local Rank = ORDER[db.auctionTabOrder] or ORDER.value
    local lists, musts, asked = {}, {}, { cap, least, budget, db.auctionTabOrder }
    for _, group in ipairs(View.SLOT_ORDER) do
        local list = {}
        for _, o in ipairs(Core.result.offers and Core.result.offers[group] or {}) do
            -- (into an empty slot any gain is enough)
            if (cap == 0 or o.source.price <= cap) and o.gain >= o.base * least then list[#list + 1] = o end
        end
        table.sort(list, function(a, b)
            local x, y = Rank(a), Rank(b)
            if x ~= y then return x > y end
            if a.source.price ~= b.source.price then return a.source.price < b.source.price end
            return Key(a) < Key(b)
        end)
        if list[1] then
            local g, tick = { group = group, list = list, best = list[1] }, ticks["slot:" .. group]
            for _, o in ipairs(list) do
                if Key(o) == picked[group] then g.best, g.put = o, true end
            end
            out[#out + 1] = g
            if tick ~= false then
                lists[group] = list
                if g.put or tick then musts[group] = g.best end
            end
            asked[#asked + 1] = group .. tostring(tick) .. (g.put and picked[group] or "")
        end
    end
    if budget > 0 then
        local key = table.concat(asked, "|")
        if not (spent and spent.offers == Core.result.offers and spent.asked == key) then
            spent = { offers = Core.result.offers, asked = key, plan = ns.Route.Spend(lists, musts, budget) }
        end
        local all = out
        out = {}
        for _, g in ipairs(all) do
            g.best = spent.plan[g.group] or g.best
            -- (what the player unticked stays, to tick it again)
            if spent.plan[g.group] or ticks["slot:" .. g.group] == false then out[#out + 1] = g else missed = missed + 1 end
        end
    end
    -- (by the order's first of each, so that a pick moves no line)
    table.sort(out, function(a, b)
        local x, y = Rank(a.list[1]), Rank(b.list[1])
        if x ~= y then return x > y end
        return a.group < b.group
    end)
    return out, missed
end

local function OfferLine(o)
    return { id = o.id, suffix = o.suffix, step = o, price = o.source.price,
        right = Coloured(C_BOUND, UI.Gain(o)),
        under = Money(o.source.price) .. "  ·  " .. UI.PerPoint(o, true),
        tip = { { Shopping.AuctionText(o.source.price, o.source.age), C_WHITE },
            { o.prevId and L["Replaces %s"]:format((ItemName(o.prevId))) or L["Fills an empty slot"], C_WHITE },
            { L["The route would keep it %s."]:format(UI.Lasts(o)), C_MUTED } } }
end

-- The "value" view's lines, the slots' and those of the slot picked, and
-- what to say without any.
local function ValueLines()
    if not Core.result.offers then return {}, {}, L["Looking at what is for sale...\n%s"]:format(Core.progressShown or "") end
    local groups, missed = Offers()
    if not groups[1] then
        if next(Core.result.offers) then
            return {}, {}, L["Nothing for sale is within the price cap, the budget and the smallest gain set above."]
        end
        return {}, {}, L["Nothing for sale beats what you wear and carry, at your level, in the prices seen."]
    end
    local shown, twoHand = groups[1], false
    for _, g in ipairs(groups) do
        if g.group == slot then shown = g end
        if g.group == "MAINHAND" and g.best.twoHand then twoHand = true end
    end
    local left, right = { { header = L["Best for each slot"], count = #groups } }, {}
    for _, g in ipairs(groups) do
        local line = OfferLine(g.best)
        line.key, line.lit = "slot:" .. g.group, g == shown
        line.sub = View.SLOT_NAME[g.group] .. (g.put and "  ·  " .. L["your pick"] or "")
        -- (each hand's best is against both hands: with a two-hander ticked, nothing for the other)
        line.off = ns.db.auctionTabBudget == 0 and g.group == "OFFHAND" and twoHand
        line.pick = function() slot = g.group end
        left[#left + 1] = line
    end
    if missed > 0 then left[#left + 1] = { note = L["Slots left out, for the budget to give more in the rest: %d."]:format(missed) } end
    -- (the offers go by the first spec picked alone)
    local specs = Core.result.specs or {}
    if specs[2] then left[#left + 1] = { note = L["By your first spec, %s."]:format(specs[1]) } end
    right[1] = { header = L["For sale: %s"]:format(View.SLOT_NAME[shown.group]), count = #shown.list }
    for _, o in ipairs(shown.list) do
        local line = OfferLine(o)
        line.noTick, line.lit, line.sub = true, o == shown.best, UI.Lasts(o)
        local put = picked[shown.group] == Key(o)
        if put then line.sub = line.sub .. "  ·  " .. L["your pick"] end
        line.tip[#line.tip + 1] = { put and L["Click: takes your pick out, for the list to choose again."]
            or L["Click: the one to buy for this slot."], C_MUTED }
        line.pick = function()
            slot, picked[shown.group] = shown.group, not put and Key(o) or nil
            -- (put in, it is bought; taken out, the slot is as it was before the player touched it)
            ticks["slot:" .. shown.group] = nil
        end
        right[#right + 1] = line
    end
    return left, right
end

---------------------------------------------------------------- buying

-- The ticked lines as Shopping.MakeList's { name, count }, each name once,
-- and the names still to load, left out.
local function Wanted()
    local wanted, unknown, seen = {}, {}, {}
    for _, line in ipairs(lines) do
        if Ticked(line) then
            local name = Shopping.SearchName(line.id, line.suffix)
            if not name then
                unknown[#unknown + 1] = (ItemName(line.id))
            elseif not seen[name] then
                seen[name] = true
                wanted[#wanted + 1] = { name = name, count = line.count }
            end
        end
    end
    return wanted, unknown
end

-- Searches `names`: in the auction addon's window, else, one alone, in the
-- game's own search bar.
local function Search(names)
    if ns.Market.Has("search") then
        ns.Market.Search(addonName, names)
    elseif names[1] then
        Shopping.SearchGame(names[1])
    end
end

local function SearchLine(line)
    local name = Shopping.SearchName(line.id, line.suffix)
    if name then Search({ name }) end
end

local function LeftOut(unknown)
    return unknown[1] and L["Left out, the name isn't loaded yet (try again): %s."]:format(table.concat(unknown, ", ")) or nil
end

---------------------------------------------------------------- the lists

local function Tooltip(row)
    local line = row.line
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink(line.suffix and ns.Sources.ItemString(line.id, line.suffix) or "item:" .. line.id)
    GameTooltip:AddLine(" ")
    for _, t in ipairs(line.tip) do GameTooltip:AddLine(t[1], t[2][1], t[2][2], t[2][3], true) end
    GameTooltip:AddLine(L["Shift-click: link in chat."] .. " " .. L["Right-click: search it at the auction house."],
        C_MUTED[1], C_MUTED[2], C_MUTED[3], true)
    GameTooltip:Show()
end

local function Row(list, i)
    local row = list.rows[i]
    if row then return row end
    row = CreateFrame("Button", nil, list.scroll.content)
    row:SetHeight(ROW - 2)
    row.card = W.Fill(row, "BACKGROUND", Kit.C_PANEL)
    row.card:SetAllPoints()
    row.mark = W.Fill(row, "ARTWORK", C_GOLD)
    row.mark:SetPoint("TOPLEFT")
    row.mark:SetPoint("BOTTOMLEFT")
    row.mark:SetWidth(2)
    W.Highlight(row)
    local function Flip()
        if row.line.noTick then return end
        ticks[row.line.key] = not Ticked(row.line)
        said = nil
        Tab.Update()
    end
    row.check = Kit.Check(row, "", W.Safe(Flip))
    row.check:SetPoint("LEFT", 8, 0)
    row.ring = row:CreateTexture(nil, "BORDER")
    row.ring:SetSize(30, 30)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(28, 28)
    row.icon:SetPoint("CENTER", row.ring, "CENTER")
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.search = W.Button(row, L["Search"], nil, 20, function() SearchLine(row.line) end)
    row.search:SetPoint("RIGHT", -8, 0)
    W.Tip(row.search, L["Search"], L["Searches it at the auction house, to buy it there."])
    row.name, row.right = W.Text(row, "body"), W.Text(row, "body")
    row.sub, row.under = W.Text(row, "small"), W.Text(row, "small")
    row.right:SetJustifyH("RIGHT")
    row.under:SetJustifyH("RIGHT")
    row.name:SetPoint("TOPLEFT", row.ring, "TOPRIGHT", 8, -2)
    row.name:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
    row.sub:SetPoint("BOTTOMLEFT", row.ring, "BOTTOMRIGHT", 8, 2)
    row.sub:SetPoint("RIGHT", row.under, "LEFT", -8, 0)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    W.On(row, "OnClick", function(self, button)
        local line = self.line
        if button == "RightButton" then
            SearchLine(line)
        elseif IsModifiedClick("CHATLINK") then
            local _, link = Info(line.suffix and ns.Sources.ItemString(line.id, line.suffix) or line.id)
            if link then ChatEdit_InsertLink(link) end
        elseif line.pick then
            line.pick()
            said = nil
            Tab.Update()
        else
            Flip()
        end
    end)
    W.On(row, "OnEnter", Tooltip)
    W.On(row, "OnLeave", function() GameTooltip:Hide() end)
    list.rows[i] = row
    return row
end

local function Head(list, i)
    local head = list.heads[i]
    if head then return head end
    head = CreateFrame("Frame", nil, list.scroll.content)
    head:SetHeight(HEADER - 2)
    head.bar = W.Fill(head, "ARTWORK", C_GOLD)
    head.bar:SetSize(3, 14)
    head.bar:SetPoint("LEFT", 2, 0)
    head.title = W.Text(head, "header")
    head.title:SetPoint("LEFT", 12, 0)
    head.count = W.Text(head, "small")
    head.count:SetPoint("LEFT", head.title, "RIGHT", 8, 0)
    list.heads[i] = head
    return head
end

local function Note(list, i)
    local note = list.notes[i]
    if not note then
        note = W.Text(list.scroll.content, "small")
        note:SetWordWrap(true)
        list.notes[i] = note
    end
    return note
end

-- Draws `entries` in `list`, `width` wide.
local function Fill(list, entries, width)
    local nRows, nHeads, nNotes, y = 0, 0, 0, 0
    list.scroll.content:SetWidth(width)
    for _, line in ipairs(entries) do
        if line.header then
            nHeads = nHeads + 1
            local head = Head(list, nHeads)
            if y > 0 then y = y + 8 end
            head:SetPoint("TOPLEFT", 0, -y)
            head:SetWidth(width)
            head.title:SetText(line.header)
            head.count:SetText(line.count == 1 and L["1 item"] or L["%d items"]:format(line.count))
            head:Show()
            y = y + HEADER
        elseif line.note then
            nNotes = nNotes + 1
            local note = Note(list, nNotes)
            note:SetPoint("TOPLEFT", 4, -(y + 6))
            note:SetWidth(width - 8)
            note:SetText(line.note)
            note:Show()
            y = y + (note:GetStringHeight() or 12) + 12
        else
            nRows = nRows + 1
            local row = Row(list, nRows)
            row.line = line
            row:SetPoint("TOPLEFT", 0, -y)
            row:SetWidth(width)
            local name, quality = ItemName(line.id, line.suffix)
            row.icon:SetTexture(Icon(line.id))
            row.ring:SetColorTexture(UI.RingColour(quality))
            row.ring:ClearAllPoints()
            row.ring:SetPoint("LEFT", line.noTick and 10 or 34, 0)
            row.check:SetShown(not line.noTick)
            if not line.noTick then row.check:SetOn(Ticked(line)) end
            Kit.Color(row.card, line.lit and Kit.C_GOLD_BG or Kit.C_PANEL)
            row.mark:SetShown(line.lit and true or false)
            row.search:SetShown(line.search and true or false)
            local edge = line.search and row.search:GetWidth() + 18 or 10
            row.right:SetPoint("TOPRIGHT", -edge, -5)
            row.under:SetPoint("BOTTOMRIGHT", -edge, 5)
            row.name:SetText(name)
            row.sub:SetText(line.sub)
            row.right:SetText(line.right)
            row.under:SetText(line.under)
            row:Show()
            y = y + ROW
        end
    end
    for i = nRows + 1, #list.rows do list.rows[i]:Hide() end
    for i = nHeads + 1, #list.heads do list.heads[i]:Hide() end
    for i = nNotes + 1, #list.notes do list.notes[i]:Hide() end
    list.scroll:Fit(y)
end

---------------------------------------------------------------- the panel

local function MakeList()
    return { scroll = Kit.Scroll(panel, ROW * 2), rows = {}, heads = {}, notes = {} }
end

local function Create()
    panel = CreateFrame("Frame", nil, AuctionHouseFrame)
    panel:Hide()
    -- (under the game's title, over what it shows behind, above its gold)
    panel:SetPoint("TOPLEFT", 4, -22)
    panel:SetPoint("BOTTOMRIGHT", -4, 27)
    panel:SetFrameLevel(AuctionHouseFrame:GetFrameLevel() + 10)
    panel:EnableMouse(true)
    if Kit.Theme() == "classic" then
        Kit.Framed(panel, "tooltip", Kit.C_WINDOW)
    else
        Kit.Skin(panel, Kit.C_WINDOW, Kit.C_EDGE_STRONG)
    end

    panel.view = W.Segmented(panel, { { "route", L["My route"] }, { "value", L["Best for gold"] } },
        function() return ns.db.auctionTabView end,
        function(view)
            ns.db.auctionTabView, said = view, nil
            Core.Open() -- (the offers are only worked out once wanted)
            Tab.Update()
        end)
    panel.view:SetPoint("TOPLEFT", PORTRAIT, -8)
    panel.view:Tip(L["What shows"], L["My route: what your gear route buys here at your level, and the materials of what it crafts. Best for gold: for each slot, what is for sale that improves what you wear for the least gold, and its alternatives."])

    panel.scan = W.Button(panel, L["Scan"], nil, 20, function()
        said = ns.Market.StartScan() and L["Scanning: the list changes once it ends."]
            or L["No scan now: one is under way, or the wait between two full scans isn't over."]
        Tab.Update()
    end)
    panel.scan:SetPoint("TOPRIGHT", -PAD, -8)
    W.Tip(panel.scan, L["Scan"], L["Starts the auction addon's own scan of the whole auction house: the prices here are as of the last one."])
    panel.scanned = W.Text(panel, "small")

    panel.who = Kit.Dropdown(panel, 130, function()
        local me = UnitName("player")
        local items = { { "", me, not viewing } }
        for _, name in ipairs(Others.Names()) do items[#items + 1] = { name, name, viewing == name } end
        return items
    end, W.Safe(function(name)
        viewing, ticks, said = name ~= "" and name or nil, {}, nil
        Tab.Update()
    end))
    panel.who:SetHeight(20)
    panel.who:SetPoint("TOPLEFT", PAD, -36)
    W.Tip(panel.who, L["Whose route"], L["What another of your characters buys here, as its route was last worked out there. The materials are less what the character you are on holds."])
    panel.open = W.Button(panel, L["Open route"], nil, 20, function()
        local frame = UI.Frame()
        if not (frame and frame:IsShown()) then UI.Toggle() end
    end)
    panel.open:SetPoint("TOPRIGHT", -PAD, -36)
    W.Tip(panel.open, L["Open route"], L["The gear route's window, with the filters that decide what it buys."])

    panel.order = W.Segmented(panel, { { "value", L["Gain for gold"] }, { "cheap", L["Cheapest"] },
            { "gain", L["Most gain"] } },
        function() return ns.db.auctionTabOrder end,
        function(order)
            ns.db.auctionTabOrder, picked, said = order, {}, nil
            Tab.Update()
        end)
    panel.order:SetPoint("TOPLEFT", PAD, -36)
    panel.order:Tip(L["Which goes first"], L["Gain for gold: the most score points for the price, where a price that is small for your level hardly counts, so that a tiny upgrade for coppers doesn't go first. Cheapest: the least gold per score point. Most gain: the most score points, whatever the price."])
    panel.forms = {}
    -- A setting's row of the "value" view, at `point` and `y`.
    local function Field(point, x, y)
        local holder = CreateFrame("Frame", nil, panel)
        holder:SetSize(FIELD, 24)
        holder:SetPoint(point, x, y)
        local form = W.Form(holder, FIELD, function()
            said = nil
            Tab.Update()
        end)
        form.holder = holder
        panel.forms[#panel.forms + 1] = form
        return form
    end
    Field("TOPRIGHT", -PAD, -36):Price("auctionTabBudget", L["Budget for it all"], L["No budget"],
        { 0, 1, 2, 3, 5, 7.5, 10, 15, 20, 30, 40, 50, 75, 100, 150, 200, 300, 500, 1000 },
        L["What you want to spend in all. The list ticks what gives the most score points together for that gold, and shows only those. What you put in yourself, or untick, stays so, and the rest is chosen around it."])
    Field("TOPLEFT", PAD - 6, -36 - LINE):Stepper("auctionTabMinGain", L["Smallest gain: %d%%"], L["Any gain"],
        L["Leaves out what improves less than this what you wear in the slot. Anything counts in an empty slot."], 0, 100, 5)
    Field("TOPRIGHT", -PAD, -36 - LINE):Price("auctionTabMaxPrice", L["Price cap"], L["At any price"],
        { 0, 0.1, 0.25, 0.5, 1, 2, 3, 5, 7.5, 10, 15, 20, 30, 40, 50, 75, 100, 150, 200, 300, 500, 1000 },
        L["The most one item may cost in this list. It doesn't change the route, whose caps are the Auction chip's."])

    panel.left, panel.right = MakeList(), MakeList()
    panel.message = W.Text(panel, "header")
    panel.message:SetPoint("CENTER", 0, 0)
    panel.message:SetWordWrap(true)
    panel.message:SetTextColor(C_MUTED[1], C_MUTED[2], C_MUTED[3])

    panel.search = W.Button(panel, L["Search"], nil, 24, function()
        local wanted, unknown = Wanted()
        local names = {}
        for i, w in ipairs(wanted) do names[i] = w.name end
        said = LeftOut(unknown)
        Tab.Update()
        if names[1] then Search(names) end
    end)
    panel.search.kind = "primary"
    panel.search:SetPoint("BOTTOMRIGHT", -PAD, 10)
    W.Tip(panel.search, L["Search"], L["Searches everything ticked at once in the auction addon's window, to buy it there."])
    panel.list = W.Button(panel, L["Make list"], nil, 24, function()
        local wanted, unknown = Wanted()
        local text = LeftOut(unknown)
        if wanted[1] then
            local list = Shopping.MakeList(Other() or UnitName("player") or "?", wanted)
            text = L["List \"%s\" made: search it from the auction house's Shopping tab."]:format(list) .. (text and " " .. text or "")
        end
        said = text
        Tab.Update()
    end)
    W.Tip(panel.list, L["Make list"], L["Replaces the auction addon's shopping list \"TiboGearRoute: <character>\" with what is ticked, to keep it for later."])
    panel.total, panel.said = W.Text(panel, "body"), W.Text(panel, "small")
    panel.total:SetPoint("BOTTOMLEFT", PAD, 23)
    panel.said:SetPoint("BOTTOMLEFT", PAD, 8)

    W.On(panel, "OnShow", function()
        said = nil
        Core.Open()
        Tab.Update()
    end)
    panel:SetScript("OnHide", W.Safe(function() GameTooltip:Hide() end))
    W.On(panel, "OnSizeChanged", function() Tab.Update() end)
end

-- What the ticked lines cost together, and how many have no price.
local function TotalText()
    local n, total, unpriced = 0, 0, 0
    for _, line in ipairs(lines) do
        if Ticked(line) then
            n = n + 1
            total, unpriced = total + (line.price or 0), unpriced + (line.price and 0 or 1)
        end
    end
    local text, budget = L["%d ticked"]:format(n), ns.db.auctionTabBudget * 10000
    if n > unpriced then text = text .. "  ·  " .. L["about %s in all"]:format(Coloured(C_WHITE, Money(total))) end
    if ns.db.auctionTabView == "value" and budget > 0 then
        text = text .. "  ·  " .. (total <= budget and L["%s left of the budget"]:format(Money(budget - total))
            or Coloured(C_EMPTY, L["%s over the budget"]:format(Money(total - budget))))
    end
    if unpriced > 0 then text = text .. "  ·  " .. Coloured(C_EMPTY, L["%d without a price, not counted"]:format(unpriced)) end
    return text, n
end

local function Place(button, shown, right)
    button:SetShown(shown)
    if not shown then return right end
    button:ClearAllPoints()
    button:SetPoint("BOTTOMRIGHT", -right, 10)
    return right + button:GetWidth() + 6
end

function Tab.Update()
    if not Tab.IsShown() then return end
    local value = ns.db.auctionTabView == "value"
    panel.view:Update()
    panel.order:SetShown(value)
    if value then panel.order:Update() end
    for _, form in ipairs(panel.forms) do
        form.holder:SetShown(value)
        if value then form:Layout(0) end
    end
    panel.who:SetShown(not value and Others.Names()[1] ~= nil)
    panel.who.text:SetText(viewing or UnitName("player"))
    panel.open:SetShown(not value)
    -- (a TiboHub older than this addon, zipped apart, starts no scan)
    local canScan = ns.Market.StartScan ~= nil and ns.Market.Has("startScan")
    panel.scan:SetShown(canScan)
    local last = TiboHub.Prices.LastScan() or 0
    panel.scanned:SetText(last > 0 and L["Last scan: %s"]:format(UI.Ago(last)) or "")
    panel.scanned:ClearAllPoints()
    panel.scanned:SetPoint("TOPRIGHT", canScan and -(PAD + panel.scan:GetWidth() + 8) or -PAD, -12)

    local left, right, message = {}, {}, nil
    if not ns.Sources.Has("auction") then
        message = L["%s is missing: only its scans say what is for sale and when it was seen."]:format(Name("prices.Age"))
    else
        local route, why = RouteShown()
        message = why
        if route and value then
            left, right, message = ValueLines()
        elseif route then
            left, message = RouteLines(route)
        end
    end
    lines = {}
    for _, line in ipairs(left) do
        if line.key then lines[#lines + 1] = line end
    end

    local top = TOP + (value and LINE or 0)
    local width, height = panel:GetWidth() - 2 * PAD, panel:GetHeight() - top - FOOT
    panel.left.scroll:SetPoint("TOPLEFT", PAD, -top)
    panel.right.scroll:SetPoint("TOPRIGHT", -(PAD + BAR), -top)
    local own = (right[1] and math.floor((width - PAD) / 2) or width) - BAR
    for _, list in ipairs({ panel.left, panel.right }) do
        list.scroll:SetSize(own, math.max(1, height))
    end
    Fill(panel.left, left, own)
    Fill(panel.right, right, own)
    panel.right.scroll:SetShown(right[1] ~= nil)
    panel.message:SetWidth(width - 120)
    panel.message:SetText(message or "")

    local text, n = TotalText()
    panel.total:SetText(lines[1] and text or "")
    panel.said:SetText(said or Core.status == "working" and Core.result
        and (Core.progressShown or L["Working out the route again..."]) or "")
    panel.search:SetLabel(L["Search %d"]:format(n))
    local edge = Place(panel.search, lines[1] ~= nil and ns.Market.Has("search"), PAD)
    edge = Place(panel.list, lines[1] ~= nil and ns.Market.Has("shoppingList"), edge)
    for _, button in ipairs({ panel.search, panel.list }) do Kit.SetState(button, n > 0 and "normal" or "disabled") end
    panel.total:SetPoint("RIGHT", panel, "RIGHT", -(edge + 6), 0)
    panel.said:SetPoint("RIGHT", panel, "RIGHT", -(edge + 6), 0)
end

-- The route's job says how far it is: the line at the foot alone, or the
-- message while there is no route yet.
function Tab.Progress()
    if not Tab.IsShown() then return end
    if panel.message:GetText() ~= "" or not Core.result then
        Tab.Update()
    elseif not said then
        panel.said:SetText(Core.progressShown or L["Working out the route again..."])
    end
end

-- Adds the tab, once, while the setting is on and the auction house's window
-- is there.
function Tab.Attach()
    -- (a TiboHub older than this addon, zipped apart, has no AuctionTabs)
    local Tabs = TiboHub.AuctionTabs
    if panel or not (ns.db and ns.db.auctionTab and Tabs and TiboHub.Has("auctiontabs.Add") and AuctionHouseFrame) then return end
    Create()
    Tabs.Add(addonName, panel, L["Route"])
end

local events = CreateFrame("Frame")
pcall(events.RegisterEvent, events, "AUCTION_HOUSE_SHOW")
-- (a frame later: the game loads its window on this event, and Auctionator adds its own tabs first)
W.On(events, "OnEvent", function() C_Timer.After(0, W.Safe(Tab.Attach)) end)
