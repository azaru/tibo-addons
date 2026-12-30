-- The undercut module: a small panel at the right of the auction house while
-- an item is in the game's own Sell tab, with the cheapest auction of it and
-- one button for each price to set: the same, less a percentage, less a
-- fixed amount (the two typed in the panel). A click writes the price in the
-- game's box and, with the panel's check on, posts the item too. An auction
-- of the player's own is matched, never undercut. A cheapest far under the
-- next one (BAIT) can be skipped, for this item only, to go by the next. Gear
-- with a random suffix goes by its own suffix, named. No price is given
-- before the game answers the search for the item just put there. The
-- price in the game's box is the button lit, and under them is what it
-- leaves after the cut, and what a vendor pays, in red when that is more.
--
-- The game's window (Blizzard_AuctionHouseUI, loaded the first time the
-- auction house opens) has two sell frames, ItemSellFrame and
-- CommoditiesSellFrame, the one in use shown. What is read of them, from that
-- addon's source for this client (Gethe/wow-ui-source, branch "forever"):
-- GetItem() (the item's location), PriceInput:GetAmount() and :SetAmount(),
-- PostItem() (what its own button runs: it checks that the item can be
-- posted; the game wants a click behind it, and Auctionator posts from its
-- own button, SaleItem.lua), SetItem and UpdatePostState (run after any
-- change of the price) hooked, and ItemSellFrame.listDisplayedItemKey (the
-- key its search results are under). GetDepositAmount is replaced on both
-- (KnownDeposit), for an error of the game's own.
-- Not tested in game, the panel's place included. Auctionator's Selling tab
-- is another window: the panel stays hidden there.
--
-- Settings, in TiboQoLDB.modules.undercut (Core.lua):
--   enabled = whether the module is on (default true)
--   percent = the percentage taken off, 0 to 99 (default 5)
--   amount = the fixed amount taken off, in copper, 1 or more (default 1)
--   post = whether a click on a price posts the item too (default false)
-- License: GPL-3.0-or-later.
local _, ns = ...
local Kit, L = TiboKit, ns.L

local WIDTH, PAD = 280, 14
local TOP = Kit.HEADER + 12 -- where the prices start, under the header
local NOTE_H, OPTION_H, GAP = 24, 34, 4 -- the line under the prices, a button, between two
local BOX_W = 70 -- the box a cut is typed in
local ICON = "Interface\\Icons\\INV_Misc_Coin_01"
local BAIT = 0.7 -- a cheapest at this share of the next price, or less, can be skipped
local AFTER_CUT = 0.95 -- what the auction house leaves of a sale (Auctionator's Constants.AfterAHCut)
local GAME_UI = "Blizzard_AuctionHouseUI"
local EVENTS = { "COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_ADDED",
    "ITEM_KEY_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT" }
local GOLD = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
local SILVER = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
local COPPER = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"
-- The letters a typed amount may use: English and Spanish.
local COINS = { g = 10000, o = 10000, s = 100, p = 100, c = 1, [""] = 1 }

local module = { key = "undercut", defaults = { enabled = true, percent = 5, amount = 1, post = false } }
module.title = L["Undercut"]
module.summary = L["Your price in one click"]
module.description = L["With an item in the auction house's Sell tab, a small panel at its right shows the cheapest "
    .. "auction and sets your price in one click: the same, less a percentage or less a fixed amount, both typed "
    .. "in the panel. The same click can post the item too. It never undercuts your own "
    .. "auctions, lets you skip a price far under the next one, and warns "
    .. "when a vendor pays more. Only the game's own Sell tab, not Auctionator's."]

local settings, active, panel, events
local skip = false -- the cheapest is skipped, for the item in the frame
local fresh = false -- the game answered the search for the item in the frame: until then its results are an older search's
local unloaded = false -- the item was put in the frame before the game had loaded it

-- The game ----------------------------------------------------------------------

-- fn(...)'s first answer, or nil when fn is missing or fails.
local function Ask(fn, ...)
    if not fn then
        return nil
    end
    local ok, value = pcall(fn, ...)
    return ok and value or nil
end

-- The sell frame in view with an item in it, and the item's location; nil
-- when there is none.
local function Selling()
    for _, frame in ipairs({ AuctionHouseFrame.CommoditiesSellFrame, AuctionHouseFrame.ItemSellFrame }) do
        local item = frame:IsVisible() and frame:GetItem()
        if item and item:IsValid() then
            return frame, item
        end
    end
end

-- Whether the game has loaded the item at `item`. Until then it may ignore a
-- search for it (Auctionator's SearchScan.lua) and its post fails (seen in
-- Journalator's log: no name, a deposit of 1 copper, the item still there).
local function Loaded(item)
    local key = Ask(C_AuctionHouse.GetItemKeyFromItem, item)
    return key and Ask(C_AuctionHouse.GetItemKeyInfo, key)
        and (not C_Item.IsItemDataCached or Ask(C_Item.IsItemDataCached, item)) and true or false
end

-- The two lowest prices the item is listed at, the cheapest first, each {
-- price, mine }: `mine` when the player has an auction at it. Nil for what
-- there is not. For an item, only auctions of the same item level and random
-- suffix, with a buyout. (The item key carries the suffix. Seen in game.)
local function Lowest(frame, item)
    local first, second
    local function Add(price, mine)
        if not first or price < first.price then
            first, second = { price = price, mine = mine }, first
        elseif price == first.price then
            first.mine = first.mine or mine
        elseif not second or price < second.price then
            second = { price = price, mine = mine }
        elseif price == second.price then
            second.mine = second.mine or mine
        end
    end
    if frame == AuctionHouseFrame.CommoditiesSellFrame then
        -- (the game lists them by price: the frame takes the first as the cheapest)
        local id = Ask(C_Item.GetItemID, item)
        for index = 1, id and Ask(C_AuctionHouse.GetNumCommoditySearchResults, id) or 0 do
            local result = Ask(C_AuctionHouse.GetCommoditySearchResultInfo, id, index)
            if result then
                if second and result.unitPrice > second.price then
                    break
                end
                Add(result.unitPrice, result.containsOwnerItem)
            end
        end
        return first, second
    end
    local listed, own = frame.listDisplayedItemKey, Ask(C_AuctionHouse.GetItemKeyFromItem, item)
    for index = 1, listed and own and Ask(C_AuctionHouse.GetNumItemSearchResults, listed) or 0 do
        local result = Ask(C_AuctionHouse.GetItemSearchResultInfo, listed, index)
        if result and result.buyoutAmount and result.itemKey.itemLevel == own.itemLevel
                and result.itemKey.itemSuffix == own.itemSuffix then
            Add(result.buyoutAmount, result.containsOwnerItem)
        end
    end
    return first, second
end

-- The random suffix of the item at `item` as its name ends ("of the Wolf"),
-- nil without one or while the names are not known.
local function Suffix(item)
    local link, id = Ask(C_Item.GetItemLink, item), Ask(C_Item.GetItemID, item)
    local name, base = link and Ask(C_Item.GetItemNameByID, link), id and Ask(C_Item.GetItemNameByID, id)
    if name and base and name:sub(1, #base + 1) == base .. " " then
        return name:sub(#base + 2)
    end
end

-- What a vendor pays for one of the item at `item`, in copper; nil when
-- nothing or not known. The game gives a price to some items no vendor buys
-- (NoVendorData.lua).
local function VendorPrice(item)
    if ns.NoVendor[Ask(C_Item.GetItemID, item) or 0] then
        return nil
    end
    local link = Ask(C_Item.GetItemLink, item)
    local price = link and select(11, C_Item.GetItemInfo(link))
    return type(price) == "number" and price > 0 and price or nil
end

-- Money ---------------------------------------------------------------------------

-- `copper` with the game's coin icons, the coins at 0 left out.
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

-- `copper` as it is typed: "1g 20s 5c", in the player's language.
local function Typed(copper)
    local parts = {}
    for _, coin in ipairs({ { math.floor(copper / 10000), L["g"] }, { math.floor(copper / 100) % 100, L["s"] },
            { copper % 100, L["c"] } }) do
        if coin[1] > 0 then
            parts[#parts + 1] = coin[1] .. coin[2]
        end
    end
    return table.concat(parts, " ")
end

-- The copper a typed amount means ("1g 20s", "50s"; a number alone is
-- copper); nil when it cannot be read or is 0.
local function ReadMoney(text)
    if text:find("[^%w%s]") then
        return nil
    end
    local total = 0
    for number, letters in text:lower():gmatch("(%d+)%s*(%a*)") do
        if not COINS[letters] then
            return nil
        end
        total = total + tonumber(number) * COINS[letters]
    end
    return total > 0 and total or nil
end

-- `price` as the auction house takes it: whole silver where it takes no
-- copper. Nil under its lowest coin, so a cut bigger than the price sets
-- none.
local function Sellable(price)
    local coin = C_AuctionHouse.SupportsCopperValues and not C_AuctionHouse.SupportsCopperValues() and 100 or 1
    price = math.floor(price / coin) * coin
    return price > 0 and price or nil
end

-- The panel -----------------------------------------------------------------------

-- Writes `price` on `button`, which sets it: lit when it is `current`, the
-- price in the game's box; nil: greyed out.
local function Offer(button, price, current)
    button.price = price
    button.text:SetText(price and Money(price) or "-")
    Kit.SetState(button, not price and "disabled" or price == current and "active" or "normal")
    local color = price and Kit.C_TEXT or Kit.C_FAINT
    button.label:SetTextColor(color[1], color[2], color[3])
end

-- Writes what `price` leaves after the cut and what a vendor pays for
-- `item`, that in red when it is more.
local function Outcome(price, item)
    local kept, vendor = math.floor(price * AFTER_CUT), VendorPrice(item)
    local better = price > 0 and vendor ~= nil and vendor > kept
    panel.kept:SetText(price > 0 and Money(kept) or "-")
    panel.vendor:SetText(vendor and Money(vendor) or "-")
    panel.vendorLabel:SetText(better and L["A vendor pays more"] or L["A vendor pays"])
    local label, value = better and Kit.C_EMPTY or Kit.C_MUTED, better and Kit.C_EMPTY or Kit.C_TEXT
    panel.vendorLabel:SetTextColor(label[1], label[2], label[3])
    panel.vendor:SetTextColor(value[1], value[2], value[3])
    panel.better = better
end

-- Shows the panel with the prices for the item being sold, or hides it.
local function Refresh()
    if not panel then
        return
    end
    local frame, item
    if active then
        frame, item = Selling()
    end
    panel:SetShown(frame ~= nil)
    if not frame then
        return
    end
    local ready = fresh and not unloaded
    local first, second
    if ready then
        first, second = Lowest(frame, item)
    end
    local bait = first and second and not first.mine and first.price <= second.price * BAIT
    local base = bait and skip and second or first
    -- The suffix named: the game's list mixes them all, without saying which.
    local suffix = Suffix(item)
    panel.cheapestLabel:SetText(suffix and L["Cheapest"] .. " " .. suffix or L["Cheapest"])
    panel.cheapest:SetText(first and Money(first.price) or "-")
    panel.nextLabel:SetShown(second ~= nil)
    panel.next:SetText(second and Money(second.price) or "")
    panel.skip:SetShown(bait and true or false)
    panel.skip:SetOn(skip)
    panel.post:SetOn(settings.post)
    local note = not ready and L["Searching..."] or not first and L["No auctions to go by."] or first.mine and L["It is yours: match it."] or ""
    panel.note:SetText(note)

    local price = frame.PriceInput:GetAmount()
    local cut = base and not base.mine
    Offer(panel.match, base and Sellable(base.price), price)
    Offer(panel.percent, cut and Sellable(base.price * (100 - settings.percent) / 100) or nil, price)
    Offer(panel.amount, cut and Sellable(base.price - settings.amount) or nil, price)
    Outcome(price, item)

    -- The line under the prices takes its room only with something in it.
    local y = TOP + 44 + ((bait or note ~= "") and NOTE_H or 0)
    panel.options:SetPoint("TOPLEFT", PAD, -y)
    panel:SetHeight(y + panel.options:GetHeight())
end

-- Sets the price on `button`, and posts the item when the player wants it so
-- and no vendor pays more. What is being typed in a box is taken first (a
-- click on a button leaves the box its focus).
local function Choose(button)
    for _, box in ipairs(panel.boxes) do
        if box:HasFocus() then
            box:Commit()
        end
    end
    local frame = Selling()
    if frame and button.price then
        frame.PriceInput:SetAmount(button.price)
        Refresh()
        if settings.post and not panel.better then
            frame:PostItem()
        end
    end
end

-- One of the buttons that set a price, the `index`th: its label at the left,
-- after the box its cut is typed in when it has one (Box), its price at the
-- right.
local function Option(index, label, title, tip)
    local button = Kit.FlatButton(panel.options, WIDTH - 2 * PAD, "", Choose)
    button:SetHeight(OPTION_H)
    button:SetPoint("TOPLEFT", 0, -(index - 1) * (OPTION_H + GAP))
    button.text:ClearAllPoints()
    button.text:SetPoint("RIGHT", -12, 0)
    button.label = Kit.Text(button)
    button.label:SetPoint("LEFT", 12, 0)
    button.label:SetText(label)
    button.tipTitle, button.tipText = title, tip
    return button
end

-- The box on `button` its cut is typed in, the same width on each so their
-- labels line up.
local function Box(button, title, tip, read, commit)
    local box = Kit.ValueBox(button, BOX_W, read, function(typed)
        commit(typed)
        Refresh()
    end)
    box:SetPoint("LEFT", 6, 0)
    box:SetJustifyH("CENTER")
    box.tipTitle, box.tipText = title, tip
    button.label:ClearAllPoints()
    button.label:SetPoint("LEFT", box, "RIGHT", 8, 0)
    panel.boxes[#panel.boxes + 1] = box
end

-- A line of text on `parent` at `point`, `y` up.
local function Line(parent, point, x, y, color, text, size)
    local line = Kit.Text(parent, "GameFontHighlightSmall", color, size)
    line:SetPoint(point, x, y)
    line:SetText(text or "")
    return line
end

local function Build()
    panel = CreateFrame("Frame", nil, AuctionHouseFrame)
    panel:SetWidth(WIDTH)
    panel:SetPoint("TOPLEFT", AuctionHouseFrame, "TOPRIGHT", 10, 0)
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    if Kit.Theme() == "classic" then
        Kit.Framed(panel, "dialog", Kit.C_WINDOW)
    else
        Kit.Skin(panel, Kit.C_WINDOW, Kit.C_EDGE_STRONG)
    end
    Kit.Header(panel, module.title, ICON, Kit.HEADER)
    panel.boxes = {}

    panel.cheapestLabel = Line(panel, "TOPLEFT", PAD, -TOP, Kit.C_MUTED, L["Cheapest"])
    panel.cheapest = Line(panel, "TOPLEFT", PAD, -(TOP + 15), Kit.C_TEXT, "", 17)
    panel.nextLabel = Line(panel, "TOPRIGHT", -PAD, -TOP, Kit.C_MUTED, L["The next"])
    panel.next = Line(panel, "TOPRIGHT", -PAD, -(TOP + 18), Kit.C_MUTED, "", 13)
    panel.cheapestLabel:SetPoint("TOPRIGHT", panel.nextLabel, "TOPLEFT", -8, 0)
    panel.cheapestLabel:SetJustifyH("LEFT")
    panel.cheapestLabel:SetWordWrap(false)

    -- One line for both: the check only shows over a note left empty.
    panel.note = Line(panel, "TOPLEFT", PAD, -(TOP + 43), Kit.C_GOLD)
    panel.skip = Kit.Check(panel, L["Skip it and go by the next"], function(_, on)
        skip = on
        Refresh()
    end)
    panel.skip:SetPoint("TOPLEFT", PAD, -(TOP + 40))
    panel.skip.tipTitle = L["Skip the cheapest"]
    panel.skip.tipText = L["The cheapest is far under the next price: a mistake, or bait to make you sell low. Checked, "
        .. "your price goes by the next one, for this item only."]

    -- The buttons and what is under them, which move down with that line.
    local options = CreateFrame("Frame", nil, panel)
    panel.options = options
    local bottom = 3 * OPTION_H + 2 * GAP + 12
    options:SetSize(WIDTH - 2 * PAD, bottom + 72)
    panel.match = Option(1, L["Same price"], L["Same price"], L["Sets the same price as the cheapest."])
    panel.percent = Option(2, L["% less"], L["Percentage"], L["Sets the cheapest price less this percentage."])
    Box(panel.percent, L["Percentage"], L["How much to take off the cheapest price, from 0 to 99%."],
        function() return ("%g"):format(settings.percent) end,
        function(typed)
            local value = tonumber((typed:gsub(",", "."):gsub("%%", "")))
            if value then
                settings.percent = math.max(0, math.min(99, value))
            end
        end)
    panel.amount = Option(3, L["less"], L["Fixed amount"], L["Sets the cheapest price less this amount."])
    Box(panel.amount, L["Fixed amount"], L["How much to take off the cheapest price: 1g 20s, 50s, 5c. A number "
        .. "alone is copper."],
        function() return Typed(settings.amount) end,
        function(typed) settings.amount = ReadMoney(typed) or settings.amount end)

    panel.post = Kit.Check(options, L["Post it with the same click"], function(_, on)
        settings.post = on
        Refresh()
    end)
    panel.post:SetPoint("TOPLEFT", 0, -(bottom - 3))
    panel.post.tipTitle = L["Post it with the same click"]
    panel.post.tipText = L["A click on a price also posts the item, with the quantity and the duration in the game's "
        .. "window. When a vendor pays more it only sets the price."]

    bottom = bottom + 28
    Line(options, "TOPLEFT", 0, -bottom, Kit.C_MUTED, L["After the cut"])
    panel.kept = Line(options, "TOPRIGHT", 0, -bottom, Kit.C_TEXT)
    panel.vendorLabel = Line(options, "TOPLEFT", 0, -(bottom + 18), Kit.C_MUTED)
    panel.vendor = Line(options, "TOPRIGHT", 0, -(bottom + 18), Kit.C_TEXT)
    panel:Hide()
    module.panel = panel
end

-- Events -------------------------------------------------------------------------

-- Makes `frame`'s deposit 0 when the game gives none, as it may: its window
-- does sums with the nil, an error on its Max button (seen in game, build
-- 1.60.1). The fix not tested in game.
local function KnownDeposit(frame)
    local deposit = frame.GetDepositAmount
    if deposit then
        frame.GetDepositAmount = function(self)
            return deposit(self) or 0
        end
    end
end

-- Builds the panel and hooks the game's sell frames, once: the hooks stay
-- with the module off, when Refresh only hides the panel.
local function Attach()
    Build()
    for _, frame in ipairs({ AuctionHouseFrame.CommoditiesSellFrame, AuctionHouseFrame.ItemSellFrame }) do
        hooksecurefunc(frame, "SetItem", function()
            skip, fresh = false, false
            local item = frame:GetItem()
            if item and item:IsValid() then
                unloaded = not Loaded(item)
                if unloaded then
                    Ask(C_Item.RequestLoadItemData, item)
                end
            end
            Refresh()
        end)
        hooksecurefunc(frame, "UpdatePostState", Refresh)
        KnownDeposit(frame)
        frame:HookScript("OnShow", Refresh)
        frame:HookScript("OnHide", Refresh)
    end
end

-- The game's news of `id`, an item's ID, for the item in the frame: its
-- search answered, or its data loaded.
local function Heard(event, id)
    local frame, item = Selling()
    if not item or id ~= Ask(C_Item.GetItemID, item) then
        return
    end
    if unloaded then
        if Loaded(item) then
            frame:SetItem(item) -- (searches again: the first search may have been ignored)
        end
    elseif event:find("SEARCH_RESULTS", 1, true) then
        fresh = true
        -- None of its suffix yet, and more pages to come: the next one, whose event comes back here.
        local listed = frame.listDisplayedItemKey
        if listed and C_AuctionHouse.HasFullItemSearchResults and not Ask(C_AuctionHouse.HasFullItemSearchResults, listed)
                and not Lowest(frame, item) then
            fresh = Ask(C_AuctionHouse.RequestMoreItemSearchResults, listed) or false
        end
    end
end

-- `what`: the addon loaded, or the item key or ID the event is about.
local function OnEvent(_, event, what)
    if event == "ADDON_LOADED" then
        if what == GAME_UI then
            events:UnregisterEvent("ADDON_LOADED")
            Attach()
            Refresh()
        end
    elseif panel and (unloaded or event:find("SEARCH_RESULTS", 1, true)) then
        Heard(event, type(what) == "table" and what.itemID or what)
        Refresh()
    end
end

-- The module ------------------------------------------------------------------

function module.Enable(moduleSettings)
    settings, active = moduleSettings, true
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
    end
    for _, event in ipairs(EVENTS) do
        events:RegisterEvent(event)
    end
    if not panel then
        if AuctionHouseFrame then
            Attach()
        else
            events:RegisterEvent("ADDON_LOADED")
        end
    end
    Refresh()
end

function module.Disable()
    active = false
    if events then
        for _, event in ipairs(EVENTS) do
            events:UnregisterEvent(event)
        end
        events:UnregisterEvent("ADDON_LOADED")
    end
    Refresh()
end

ns.AddModule(module)
