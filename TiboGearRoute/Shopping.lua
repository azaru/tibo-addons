local addonName, ns = ...

-- What a route has to buy, and how it is bought: the window's Buy (UI.lua)
-- and the auction house's tab (AuctionTab.lua) list and tick it each their
-- own way.
--   names       an item's name as shown, and as the auction house searches it
--   what to buy Shopping.Items: the route's auction house items and crafts at
--               the character's level (a twink's final set: all of them, and
--               its enchants); Shopping.Materials: what crafts take
--   buying      the auction addon's shopping list "TiboGearRoute:
--               <character>" (Shopping.MakeList), and searches, in its
--               window or in the game's own search bar
-- The player buys: nothing here does.
-- License: GPL-3.0-or-later.

local Shopping = {}
ns.Shopping = Shopping

local Sources, Others, L = ns.Sources, ns.Others, ns.L
local Money = ns.W.Money

local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo

---------------------------------------------------------------- names

-- Item `id`'s name in its quality colour, and its quality (nil: not loaded).
-- With random suffix `suffix` (a bonus ID), its name with it.
function Shopping.ItemName(id, suffix)
    local name, _, quality = Info(id)
    name = suffix and Info(ns.Sources.ItemString(id, suffix)) or name
        or ns.Catalog.Name(id) or L["item %d"]:format(id)
    local c = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if c and c.hex then return c.hex .. name .. "|r", quality end
    return name, quality
end
local ItemName = Shopping.ItemName

-- The name of enchant `e` (Enchants.lua's): its item's, or its spell's.
function Shopping.EnchantName(e)
    if e.item then return (ItemName(e.item)) end
    local Name = (C_Spell and C_Spell.GetSpellName) or GetSpellInfo
    return Name and Name(e.spell) or L["enchantment %d"]:format(e.spell)
end

-- "12g, seen today": what the price addon last saw of an item.
function Shopping.AuctionText(price, age)
    if age == 0 then return L["%s, seen today"]:format(Money(price)) end
    if age == 1 then return L["%s, seen yesterday"]:format(Money(price)) end
    return L["%s, seen %d days ago"]:format(Money(price), age)
end

-- What the auction house's exact search takes for item `id` with random
-- suffix `suffix` (nil: none): its whole name, "... of the Bear" included, as
-- the item's own finds nothing then; nil while it isn't loaded.
function Shopping.SearchName(id, suffix)
    if suffix then return (Info(Sources.ItemString(id, suffix))) end
    return Info(id) or ns.Catalog.Name(id)
end

---------------------------------------------------------------- what to buy

-- The auction house steps and crafts of route `result` (Core.result, or one
-- kept for another character; nil: none) at the character's level now, once
-- each, then the auction sources the price caps leave out then (`missed`); not
-- what the levels rule skips (result.skipped):
-- { { key, id, suffix, price (a craft's: its materials', if known), age,
--     craft (its source, for a craft), missed, step (the route's) }, ... },
-- and the names of the crafts whose materials aren't known, left out.
-- A twink's enchants not on their piece yet come last, each with `enchant`
-- (step.enchant) and `name`: a craft, or an item used on the piece to buy
-- (once for several pieces: `count`).
function Shopping.Items(result)
    local items, seen, unknown = {}, {}, {}
    local upTo = result and (result.twink or result.level)
    for _, step in ipairs(result and result.steps or {}) do
        local key = step.suffix and (step.id .. ":" .. step.suffix) or step.id
        local craft = step.source.type == "craft" and step.source or nil
        if step.level <= upTo and craft and not seen[key] and not Sources.Materials(craft.recipe) then
            seen[key] = true
            unknown[#unknown + 1] = (ItemName(step.id))
        elseif step.level <= upTo and (craft or step.source.type == "auction") and not seen[key] then
            seen[key] = true
            items[#items + 1] = { key = key, id = step.id, suffix = step.suffix, price = step.source.price,
                age = step.source.age, craft = craft, step = step }
        end
    end
    -- (a craft left out by price isn't bought here)
    for _, step in ipairs(result and result.missed or {}) do
        local key = step.suffix and (step.id .. ":" .. step.suffix) or step.id
        if step.level <= upTo and step.source.type == "auction" and not seen[key] then
            seen[key] = true
            items[#items + 1] = { key = key, id = step.id, suffix = step.suffix, price = step.source.price,
                age = step.source.age, missed = true, step = step }
        end
    end
    for _, step in ipairs(result and result.steps or {}) do
        local e = step.enchant
        local name = e and not e.done and Shopping.EnchantName(e)
        if not name then
            -- (none, or on it already)
        elseif e.quest then
            -- (a quest gives it: nothing to buy)
        elseif e.buy then
            local key = "enchant:" .. e.item
            local own = seen[key]
            if own then
                own.count = (own.count or 1) + 1
            else
                own = { key = key, id = e.item, price = e.price, age = e.age, step = step, enchant = e, name = name }
                seen[key], items[#items + 1] = own, own
            end
        elseif e.recipe and Sources.Materials(e.recipe) then
            items[#items + 1] = { key = ("enchant:%s:%d:%d"):format(step.group, step.slot, e.spell), id = e.item,
                price = e.price, craft = e, step = step, enchant = e, name = name }
        else
            unknown[#unknown + 1] = name
        end
    end
    return items, unknown
end

-- What `crafts` (Shopping.Items' items with `craft`) take, the same material
-- once, in the order met: { { id, count (all of it), short (`count`, or with
-- `less` what this character lacks of it: 0 or less when it has enough),
-- name (nil: not loaded), vendor (vendors sell it) }, ... }.
function Shopping.Materials(crafts, less)
    local faction = UnitFactionGroup("player") == "Horde" and "H" or "A"
    local list, byId = {}, {}
    for _, item in ipairs(crafts) do
        for _, m in ipairs(Sources.Materials(item.craft.recipe) or {}) do
            local own = byId[m.itemID]
            if not own then
                own = { id = m.itemID, count = 0 }
                byId[m.itemID], list[#list + 1] = own, own
            end
            own.count = own.count + m.count
        end
    end
    for _, m in ipairs(list) do
        m.short = m.count - (less and Others.Held(m.id) or 0)
        m.name = Shopping.SearchName(m.id)
        m.vendor = Sources.VendorKind(m.id, faction) and true or false
    end
    return list
end

---------------------------------------------------------------- buying

-- Replaces the auction addon's shopping list for character `who` with
-- `wanted`: { { name, count (nil: no quantity) }, ... }. Returns its name.
function Shopping.MakeList(who, wanted)
    local list, terms = "TiboGearRoute: " .. who, {}
    for i, w in ipairs(wanted) do terms[i] = ns.Market.SearchTerm(addonName, w.name, w.count) end
    ns.Market.MakeList(addonName, list, terms)
    return list
end

-- The game's own auction house search bar, nil without it.
function Shopping.SearchBar()
    local house = _G.AuctionHouseFrame
    local bar = type(house) == "table" and house.SearchBar
    local box = type(bar) == "table" and bar.SearchBox
    if type(box) ~= "table" or not box.SetText then return nil end
    return house, bar, box
end

-- Searches `name` in that bar, on Buy (from Sell, Auctions or another
-- addon's tab too); buying stays in the game's window. Not tested in game:
-- Forever Leveling BiS searches the same way.
function Shopping.SearchGame(name)
    local house, bar, box = Shopping.SearchBar()
    if not house then return end
    if bar.IsVisible and not bar:IsVisible() then
        local tab = _G.AuctionHouseFrameBuyTab
        if tab and tab.Click then tab:Click() end
        if not bar:IsVisible() and house.SetDisplayMode and _G.AuctionHouseFrameDisplayMode then
            house:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
        end
    end
    box:SetText(name)
    -- (an addon that replaces the window may take the name and empty the box: nothing left to search here)
    if box:GetText() ~= name then return end
    if bar.StartSearch then
        bar:StartSearch()
    elseif bar.SearchButton and bar.SearchButton.Click then
        bar.SearchButton:Click()
    end
end
