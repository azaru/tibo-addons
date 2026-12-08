local _, ns = ...

-- The window (/tgr, /tibogearroute), in TiboKit's look (Widgets.lua).
--   header       the character and level range; Refresh, Vetoed, Settings
--   filter bar   Sources and Specs (they change the route), Group by (level,
--                slot, source or dungeon) and which levels show (the list only)
--   list         the steps under folding headers. A step:
--                  [icon] Item name                          +18%
--                         Legs · Quest: Name          until level 38
--                Hover: the item's tooltip, what it replaces, the source.
--                Shift-click links it. The cross at its right vetoes it:
--                a vetoed item is never planned again.
--   Vetoed       the vetoed items instead of the route, to accept them again
--   footer       the state: working, loading (the list may change), complete
-- /tgr debug | reset | refresh | shot (a screenshot of the window, for
-- checking how it looks).
-- Where the window opens is TiboKit's to keep (TiboKitDB); an ns.db.window
-- of this addon's is handed to it the first time the window is made.
-- Its texts are in the player's language (ns.L, Locale.lua); /tgr debug's
-- lines stay English, for bug reports.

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
-- 12g 40s: a price in copper, in words.
local function Money(copper)
    local gold, silver = math.floor(copper / 10000), math.floor(copper % 10000 / 100)
    if gold > 0 then return silver > 0 and L["%dg %ds"]:format(gold, silver) or L["%dg"]:format(gold) end
    return silver > 0 and L["%ds"]:format(silver) or L["%dc"]:format(copper)
end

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

-- "+12%": what a step (or one spec's part of it) adds over what it replaces.
local function Gain(step)
    return step.prevScore > 0 and ("+%d%%"):format((step.score / step.prevScore - 1) * 100 + 0.5) or L["new"]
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
    row.name:SetPoint("TOPRIGHT", -104, -5)
    row.sub = W.Text(row, "small")
    row.sub:SetPoint("BOTTOMLEFT", 46, 5)
    row.sub:SetPoint("BOTTOMRIGHT", -140, 5)
    row.chip = W.Fill(row, "BORDER", C_BOUND, 0.14)
    row.gain = W.Text(row, "body")
    row.gain:SetPoint("TOPRIGHT", -40, -5)
    row.gain:SetJustifyH("RIGHT")
    row.chip:SetPoint("RIGHT", row.gain, "RIGHT", 5, 0)
    row.lasts = W.Text(row, "small")
    row.lasts:SetPoint("BOTTOMRIGHT", -40, 5)
    row.lasts:SetJustifyH("RIGHT")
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
            TipLine(step.level <= Core.result.level and L["TiboGearRoute: now, kept %s"]:format(Lasts(step))
                or L["TiboGearRoute: at level %d, kept %s"]:format(step.level, Lasts(step)), C_GOLD)
            TipLine(SourceText(step.source), C_WHITE, true)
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
            -- (several specs at once: what it is for each spec that plans it)
            for _, own in ipairs(step.specs or {}) do
                TipLine(own.prevId and L["%s: %s at level %d, kept %s, replaces %s"]:format(own.label, Gain(own), own.level,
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
            Kit.Color(h.bar, line.source and W.SOURCE[line.source] or C_GOLD)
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
                row.lasts:SetText(Lasts(step) .. (step.level > result.weightsTo and " *" or ""))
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

-- The bar's lines: a grey label, then controls left to right. The Specs line
-- shows only when Forever Leveling BiS has more than one spec line.
local LINE, LABEL = 26, 58

local function BarLine(bar, n, text)
    local label = W.Text(bar, "small", text)
    label:SetPoint("LEFT", bar, "TOPLEFT", 8, -(4 + (n - 1) * LINE + 11))
    return label
end

local function Place(bar, n, controls)
    local x = LABEL
    for _, control in ipairs(controls) do
        control:ClearAllPoints()
        control:SetPoint("LEFT", bar, "TOPLEFT", x, -(4 + (n - 1) * LINE + 11))
        x = x + control:GetWidth() + 4
    end
end

local function Rerun()
    UI.UpdateSettings()
    ns.Settings.Update() -- (its spec switches)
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

local function CreateBar()
    local bar = Kit.Card(frame, WIDTH - 2 * PAD, 60)
    bar:SetPoint("TOPLEFT", PAD, -(Kit.HEADER + 9))
    bar:SetPoint("TOPRIGHT", -PAD, -(Kit.HEADER + 9))
    frame.bar = bar
    bar.sourcesLabel = BarLine(bar, 1, L["Sources"])
    bar.sources = {}
    for i, key in ipairs({ "quests", "dungeons", "crafting", "vendors", "auction", "owned" }) do
        local kind = View.SOURCE_ORDER[i]
        local chip = W.Chip(bar, View.SOURCE_NAME[kind], W.SOURCE[kind],
            function() return ns.db[key] end,
            function(on) ns.db[key] = on Rerun() end)
        chip.kind = kind
        chip.needs = SOURCE_NEEDS[kind]
        bar.sources[i] = chip
    end
    Place(bar, 1, bar.sources)
    bar.specsLabel = BarLine(bar, 2, L["Specs"])
    bar.specs = {}
    bar.multi = W.Chip(bar, L["Several"], nil,
        function() return ns.db.multiSpec end,
        function(on) ns.db.multiSpec = on Rerun() end)
    W.Tip(bar.multi, L["Several specs at once"], L["Off: the route is for one spec, the one you pick. On: pick several, and each gets its own route in the same list."])
    bar.viewLabel = W.Text(bar, "small", L["Group by"])
    bar.view = W.Segmented(bar, { { "level", L["Level"] }, { "slot", L["Slot"] }, { "source", L["Source"] },
        { "dungeon", L["Dungeon"] } },
        function() return ns.db.view end,
        function(value) ns.db.view = value UI.Update() end)
    bar.range = W.Segmented(bar, { { "all", L["All levels"] }, { "now", L["Now"] }, { "soon", L["Next 5"] } },
        function() return ns.db.range end,
        function(value) ns.db.range = value UI.Update() end)
end

local function UpdateBar()
    local bar = frame.bar
    for _, chip in ipairs(bar.sources) do
        chip:Update()
        local has = chip.needs.has()
        chip:SetAlpha(has and 1 or 0.35) -- (its addon is missing)
        W.Tip(chip, View.SOURCE_NAME[chip.kind], has and L["Whether gear from this kind of source is planned. It changes the route."]
            or L["%sNothing to plan from here:|r it needs %s, which isn't installed or enabled."]:format(W.Hex(C_EMPTY), chip.needs.text),
            L["Settings has the details of each kind, and the addons that are missing."])
    end
    local lines = Core.Lines()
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
            W.Tip(chip, L["Spec"], L["The spec the route is for, by its own scores. With Several lit, every spec lit gets its own route in the same list: an item they share shows once, the others say which spec they are for."],
                L["The specs are the lines set up in Forever Leveling BiS."])
            bar.specs[i] = chip
        end
        chip:SetLabel(line.label)
        chip:Update()
        chip:SetShown(several)
    end
    for i = #lines + 1, #bar.specs do bar.specs[i]:Hide() end
    bar.specsLabel:SetShown(several)
    bar.multi:Update()
    bar.multi:SetShown(several)
    if several then
        local controls = {}
        for i = 1, #lines do controls[i] = bar.specs[i] end
        controls[#controls + 1] = bar.multi
        Place(bar, 2, controls)
    end
    local viewLine = several and 3 or 2
    bar.viewLabel:ClearAllPoints()
    bar.viewLabel:SetPoint("LEFT", bar, "TOPLEFT", 8, -(4 + (viewLine - 1) * LINE + 11))
    Place(bar, viewLine, { bar.view, bar.range })
    bar.view:Update()
    bar.range:Update()
    bar:SetHeight(4 + viewLine * LINE + 2)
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
    W.Tip(settings, L["Settings"], L["Every kind of source in detail, how eagerly to swap, which slots and dungeons count."])
    frame.settings = settings
    local vetoed = W.Button(frame, L["Vetoed"], nil, 24, function()
        mode = mode == "veto" and "route" or "veto"
        UI.Update()
    end)
    vetoed:SetPoint("RIGHT", settings, "LEFT", -4, 0)
    W.Tip(vetoed, L["Vetoed items"], L["Shows the items you vetoed instead of the route, to accept them again. Click again for the route."],
        L["Veto an item with the cross at its right."])
    frame.vetoed = vetoed
    local refresh = W.Button(frame, L["Refresh"], nil, 24, function() Core.Refresh(true) end)
    refresh:SetPoint("RIGHT", vetoed, "LEFT", -4, 0)
    frame.subtitle:SetPoint("RIGHT", refresh, "LEFT", -8, -1) -- (a long name is cut, not run under the buttons)
    W.Tip(refresh, L["Refresh"], L["Scores every item again instead of using the saved scores."],
        L["Rarely needed: the route follows your gear, level, quests and settings on its own."])

    CreateBar()

    frame.list = Kit.Scroll(frame, ROW * 2)
    frame.list:SetPoint("TOPLEFT", frame.bar, "BOTTOMLEFT", 0, -8)
    frame.list:SetPoint("BOTTOMRIGHT", -(PAD + 10), 34)
    frame.list.content:SetWidth(LIST_WIDTH)

    frame.message = W.Text(frame, "header")
    frame.message:SetPoint("CENTER", frame.list, "CENTER")
    frame.message:SetWidth(LIST_WIDTH - 60)
    frame.message:SetJustifyH("LEFT")
    frame.message:SetWordWrap(true)
    frame.message:SetTextColor(C_MUTED[1], C_MUTED[2], C_MUTED[3])

    -- (the kit's status bar: the state on the left, Undo veto on the right)
    frame.note = frame.statusLine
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
    frame.note:SetWidth(WIDTH - 64 - (frame.undo:IsShown() and frame.undo:GetWidth() or 0)) -- (room for Undo veto)
    frame.subtitle:SetText(result and L["%s  ·  level %d to %d"]:format(UnitName("player"), result.level, result.maxLevel) or "")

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
        lines, shown = View.Lines(steps, { view = ns.db.view, range = ns.db.range, level = result.level,
            folded = ns.db.folded, dungeons = dungeons })
        if #steps == 0 then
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
        local parts = { W.Hex(C_BOUND) .. L["Complete"] .. "|r", table.concat(result.specs, " + "), count }
        if late then parts[#parts + 1] = L["* stat weights change after level %d"]:format(result.weightsTo) end
        local missing = MissingCount()
        if missing > 0 then
            parts[#parts + 1] = W.Hex(C_EMPTY) .. (missing == 1 and L["1 addon missing (see Settings)"]
                or L["%d addons missing (see Settings)"]:format(missing)) .. "|r"
        end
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

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("QUEST_TURNED_IN")
W.On(events, "OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        Kit.Data.Scores.OnChanged(Changed)
    elseif frame and frame:IsShown() then
        -- (a quest turned in: its rewards are no longer a source)
        Core.Refresh()
    end
end)
