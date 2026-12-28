local addonName, ns = ...

-- Records what the client data can't tell us, into TiboCraftProfitDB (account-wide):
--   trainer[spellID]  = { skill, prof, cost, seen, build }  skill needed to learn a trainer recipe
--   merchant[itemID]  = { price, qty, limited, seen, build } items merchants sell for gold; and, not exported, npc,
--                       times, had, counted, out (ns.GoodsOdds)
--   disenchant[itemID] = { q quality, il item level, c item class, n times disenchanted, seen, build,
--     r = { [matID] = { n times it dropped, total count, min, max, flagged } } } disenchant results
-- tools/import_recorded.py merges these into the shipped data.
-- And, not exported, what each vendor had on your last visit:
--   vendorVisits[npcID] = { seen, has = { [itemID] = how many left, or true for no limit }, visits, counted, had =
--     { [itemID] = on how many of those visits it had it } (ns.VendorOdds; visits an hour apart or more, the last
--     counted at `counted`; none in older saves), part (true: not all of its items were read, so one not in `has` may
--     be there; `visits` leaves those out) }: only the recipe items it
--     sold for gold (has is nil for none). A vendor sold out of one doesn't list it, it seems (Jangdor Swiftstrider
--     had no Living Shoulders to show: seen in game, 2026-12-18).
-- And the player's own flow ledger, which isn't exported:
--   flow["realm-faction"] = { since = when recording began, then one entry per craft, disenchant or write-off,
--     oldest first }
--     { t time, f first cast's time, s spellID, n crafts, i item made, y made per craft, r = { itemID, count, price,
--       ... } }: a craft, with each material's count per craft and what it cost to buy then (ns.BuyPrice; 0: no
--       price). Casts of one recipe within 60 s of the entry's first are one entry: n counts them and t is the last
--       one's. Entries from before f was kept have none: theirs merged within 60 s of the last cast.
--     { t time, d itemID, p its auction price then (0: none), r = { matID, count, ... }, v = { matID's price then,
--       ... } }: a disenchant; v (one price per pair in r, each from ns.BuyPrice, 0: none) is missing from older ones
--     { t time, w itemID, n count }: a write-off (Flow.lua's ns.FlowWriteOff), stock that left without a sale
-- License: GPL-3.0-or-later.

local L = ns.L

local function Build()
  return tonumber((select(2, GetBuildInfo())))
end

local function ItemIDFromLink(link)
  return link and tonumber(link:match("item:(%d+)"))
end

-- Trainer services only carry a name and a crafted item link, so match them to recipes of
-- the trainer's profession by the item they make, then by name.
local recipesByProfession
local function MatchRecipes(profession, name, itemID)
  if not recipesByProfession then
    recipesByProfession = {}
    for spellID, recipe in pairs(ns.Recipes) do
      local list = recipesByProfession[recipe.p] or {}
      recipesByProfession[recipe.p] = list
      table.insert(list, spellID)
    end
  end
  local byItem, byName = {}, {}
  for _, spellID in ipairs(recipesByProfession[profession] or {}) do
    local recipe = ns.Recipes[spellID]
    if itemID and recipe.m and recipe.m[1] == itemID then table.insert(byItem, spellID) end
    if recipe.n == name then table.insert(byName, spellID) end
  end
  return #byItem > 0 and byItem or byName
end

-- Show every service (available, unavailable, already known) while scanning, then put the
-- player's filter back.
local FILTERS = { "available", "unavailable", "used" }
local function WithAllTrainerServices(fn)
  if not (GetTrainerServiceTypeFilter and SetTrainerServiceTypeFilter) then return fn() end
  local saved = {}
  for _, f in ipairs(FILTERS) do
    -- Forever's client takes a boolean here; Classic Era took 1/0.
    saved[f] = GetTrainerServiceTypeFilter(f) and true or false
    SetTrainerServiceTypeFilter(f, true)
  end
  if ExpandTrainerSkillLine then ExpandTrainerSkillLine(0) end
  -- Restore the player's filter even if the scan errors.
  local ok, err = pcall(fn)
  for _, f in ipairs(FILTERS) do SetTrainerServiceTypeFilter(f, saved[f]) end
  if not ok then error(err, 0) end
end

local scanningTrainer = false
local function ScanTrainer()
  if scanningTrainer then return end -- changing filters fires TRAINER_UPDATE
  scanningTrainer = true
  local now, build, recorded = time(), Build(), 0
  local ok, err = pcall(WithAllTrainerServices, function()
    -- Services without a skill requirement (e.g. the profession rank itself) still tell us
    -- which profession this trainer teaches. The skill is named in the client's language: ns.Profession turns it
    -- into the data's name (not tested in game on a Spanish client).
    local profession
    for i = 1, GetNumTrainerServices() do
      profession = ns.Profession((GetTrainerServiceSkillReq(i)))
      if profession then break end
    end
    for i = 1, GetNumTrainerServices() do
      local name, _, category = GetTrainerServiceInfo(i)
      if name and category ~= "header" then
        local skillName, skillLevel = GetTrainerServiceSkillReq(i)
        local prof = ns.Profession(skillName) or profession
        local itemID = GetTrainerServiceItemLink and ItemIDFromLink(GetTrainerServiceItemLink(i))
        for _, spellID in ipairs(prof and MatchRecipes(prof, name, itemID) or {}) do
          TiboCraftProfitDB.trainer[spellID] = {
            skill = skillLevel or 1, prof = prof, cost = GetTrainerServiceCost and GetTrainerServiceCost(i) or nil,
            seen = now, build = build,
          }
          recorded = recorded + 1
        end
      end
    end
  end)
  scanningTrainer = false
  if not ok then error(err, 0) end
  ns.Refresh()
  return recorded
end

local function MerchantItem(i)
  if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
    local info = C_MerchantFrame.GetItemInfo(i)
    if info then return info.price, info.stackCount, info.numAvailable, info.hasExtendedCost end
    return nil
  end
  local _, _, price, qty, numAvailable, _, _, extendedCost = GetMerchantItemInfo(i)
  return price, qty, numAvailable, extendedCost
end

-- The NPC whose window is open; nil when the game doesn't say. Seen in game (2026-12-23).
local function OpenNpc()
  local guid = UnitGUID and UnitGUID("npc")
  if not guid or issecretvalue and issecretvalue(guid) then return nil end
  return tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
end
-- Whether the open vendor's item `i` is one it has few of, with some left.
function ns.VendorLimited(i)
  local _, _, left = MerchantItem(i)
  return (left or -1) > 0
end
-- How many of recipe item `itemID` vendor `npc` had on your last visit (true: no limit; 0: it didn't list it), and
-- when that was; nil when never visited.
function ns.VendorStock(npc, itemID)
  local visit = TiboCraftProfitDB and TiboCraftProfitDB.vendorVisits and TiboCraftProfitDB.vendorVisits[npc]
  local left = visit and (visit.has and visit.has[itemID] or not visit.part and 0)
  if left then return left, visit.seen end
end

-- On how many of your visits vendor `npc` had recipe item `itemID`, and how many visits those were.
function ns.VendorOdds(npc, itemID)
  local visit = TiboCraftProfitDB and TiboCraftProfitDB.vendorVisits and TiboCraftProfitDB.vendorVisits[npc]
  if not visit then return 0, 0 end
  if not visit.visits then return visit.has and visit.has[itemID] and 1 or 0, 1 end
  local had = visit.had[itemID] or 0
  return had, math.max(had, visit.visits)
end

-- The chance, 0 to 1, that a vendor has item `itemID`, no recipe, which it keeps few of: from the visits to the last one
-- that had it (merchant[itemID]'s npc, times: how many, had: how many with some left, counted: the last one's time),
-- starting at a half; and how many visits. How soon it restocks isn't known: sold out counts as such for 6 hours.
function ns.GoodsOdds(itemID)
  local m = TiboCraftProfitDB.merchant[itemID]
  local times, had = m and m.times or 0, m and m.had or 0
  if m and m.out and time() - m.counted < 6 * 3600 then return 0, times end
  return (had + 1) / (times + 2), times
end

local function ScanMerchant()
  local now, build, left = time(), Build(), {} -- left[itemID]: how many of one it keeps few of
  local npc, has, whole = OpenNpc(), {}, GetMerchantNumItems() > 0
  -- A filtered window leaves items out, which isn't being sold out (ReadMerchant shows them all where it can).
  if GetMerchantFilter and LE_LOOT_FILTER_ALL and GetMerchantFilter() ~= LE_LOOT_FILTER_ALL then whole = false end
  for i = 1, GetMerchantNumItems() do
    local itemID = GetMerchantItemID(i)
    local price, qty, numAvailable, extendedCost = MerchantItem(i)
    if not (itemID and price) then whole = false end
    -- Skip items bought with currency or other items, and ones not loaded yet.
    if itemID and price and price > 0 and not extendedCost then
      local old = TiboCraftProfitDB.merchant[itemID] or {}
      left[itemID] = (numAvailable or -1) >= 0 and numAvailable or nil
      TiboCraftProfitDB.merchant[itemID] = { npc = npc or old.npc, times = old.times, had = old.had, counted = old.counted,
        out = old.out,
        price = price / math.max(qty or 1, 1), qty = qty,
        limited = (numAvailable or -1) >= 0 or nil, seen = now, build = build,
      }
      if ns.PatternItems()[itemID] then has[itemID] = (numAvailable or -1) < 0 or numAvailable end
    end
  end
  for itemID, m in pairs(npc and whole and TiboCraftProfitDB.merchant or {}) do
    if m.npc == npc and m.limited and now - (m.counted or 0) >= 3600 then
      m.times, m.counted, m.out = (m.times or 0) + 1, now, (left[itemID] or 0) == 0 or nil
      if not m.out then m.had = (m.had or 0) + 1 end
    end
  end
  ns.AlertRecipes(has)
  ns.lastVendor = string.format("%s, %s", npc and "NPC " .. npc or "no NPC ID", whole and "all its items read"
    or "not all its items read (filter " .. tostring(GetMerchantFilter and GetMerchantFilter()) .. ")") -- (/tcp debug)
  if npc and (whole or next(has)) then
    TiboCraftProfitDB.vendorVisits = TiboCraftProfitDB.vendorVisits or {}
    local old = TiboCraftProfitDB.vendorVisits[npc]
    local visit = { seen = now, has = next(has) and has or nil, visits = old and (old.visits or 1) or 0,
      counted = old and (old.counted or old.seen), had = old and old.had or {}, part = not whole or nil }
    if old and not old.visits then for itemID in pairs(old.has or {}) do visit.had[itemID] = 1 end end -- (an older save's)
    if not visit.counted or now - visit.counted >= 3600 then
      visit.visits, visit.counted = visit.visits + (whole and 1 or 0), now
      for itemID in pairs(has) do visit.had[itemID] = (visit.had[itemID] or 0) + 1 end
    end
    TiboCraftProfitDB.vendorVisits[npc] = visit
  end
  ns.Refresh()
  return whole
end

-- The vendor's window opens filtered (to the player's class, it seems), which leaves items out: read with every item
-- shown, then the player's filter put back. Changing the filter may fire MERCHANT_UPDATE, at once or later: what comes
-- within a second of a whole read is let go, and one that can't be read whole is tried `TRIES` times a visit.
-- Seen in game, 2026-12-23: a vendor read whole. Not seen: when the filter's own updates come.
local TRIES = 10
local reading, readAt, tries = false, nil, 0
local function ReadMerchant(opened)
  if reading then return end
  if opened then readAt, tries = nil, 0 end
  local filter = GetMerchantFilter and SetMerchantFilter and LE_LOOT_FILTER_ALL and GetMerchantFilter()
  if not filter or filter == LE_LOOT_FILTER_ALL then return ScanMerchant() end
  if tries >= TRIES or readAt and GetTime() - readAt < 1 then return end
  reading = true
  SetMerchantFilter(LE_LOOT_FILTER_ALL)
  local ok, whole = pcall(ScanMerchant)
  SetMerchantFilter(filter) -- even if the scan errors
  reading = false
  if not ok then error(whole, 0) end
  if whole then readAt = GetTime() else tries = tries + 1 end
end

ns.ScanTrainer = ScanTrainer

-- Disenchanting: the cast tells us a disenchant happened, the loot window what it gave. The item
-- comes from the loot source where the client has it, else from the bag item clicked while
-- targeting the spell.
local DISENCHANT = 13262
local GetItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
local GetContainerItemID = C_Container and C_Container.GetContainerItemID or GetContainerItemID
local clickedItem, pendingDisenchant -- { itemID, time }
-- Quest items (not gear) that disenchant into Luminous Residue, which only their quests want: Crude Wax Effigy and Hexed
-- Pendant, the only ones whose text in the client data says they can be disenchanted. Not recorded. Seen in game: the Pendant.
local QUEST_DISENCHANTS = { [247883] = true, [275724] = true }

-- Left-clicking a bag item while targeting picks it up; right-clicking (and /use) uses it.
local function OnBagItemClick(bag, slot)
  if SpellIsTargeting and SpellIsTargeting() and GetContainerItemID then
    clickedItem = { itemID = GetContainerItemID(bag, slot), time = GetTime() }
  end
end
for _, name in ipairs({ "UseContainerItem", "PickupContainerItem" }) do
  if C_Container and C_Container[name] then hooksecurefunc(C_Container, name, OnBagItemClick) end
  if _G[name] then hooksecurefunc(name, OnBagItemClick) end
end

local function LootSourceItem()
  if not (GetLootSourceInfo and C_Item and C_Item.GetItemIDByGUID) then return nil end
  local guid = GetLootSourceInfo(1)
  return guid and guid:match("^Item%-") and C_Item.GetItemIDByGUID(guid) or nil
end

StaticPopupDialogs.TIBOCRAFTPROFIT_DISENCHANT_FOUND = {
  text = "%s", button1 = L["Copy export"], button2 = L["Close"],
  OnAccept = function() ns.ShowExport() end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

-- /tcp testdisenchant: treat every result of the next disenchant as unexpected, to try the popup.
-- The disenchant is still recorded; the test doesn't stop real surprises from popping up later.
local testNextDisenchant = false
function ns.TestNextDisenchant()
  testNextDisenchant = true
  print(L["TiboCraftProfit: your next disenchant will show the \"didn't expect\" popup as a test."])
end

-- The flow ledger's events: crafts and disenchants, which no other addon logs, and write-offs. What was bought and
-- sold comes from the ledger addon's log (TiboHub.Ledger) when the ledger is read, so nothing else is kept here.
-- ns.FlowLog(): this realm and faction's log, begun now when there is none.
local function Flow()
  TiboCraftProfitDB.flow = TiboCraftProfitDB.flow or {}
  local key = (GetRealmName() or "") .. "-" .. (UnitFactionGroup("player") or "")
  TiboCraftProfitDB.flow[key] = TiboCraftProfitDB.flow[key] or { since = time() }
  return TiboCraftProfitDB.flow[key]
end
ns.FlowLog = Flow

local function RecordCraft(spellID)
  if ns.JobCrafted then ns.JobCrafted(spellID) end -- (Jobs.lua loads after this file)
  local recipe, flow = ns.Recipes[spellID], Flow()
  local last = flow[#flow]
  if last and last.s == spellID and time() - (last.f or last.t) < 60 then
    last.n, last.t = last.n + 1, time()
    return
  end
  local used = {}
  for i = 1, #(recipe.r or {}), 2 do
    table.insert(used, recipe.r[i])
    table.insert(used, recipe.r[i + 1])
    table.insert(used, (ns.BuyPrice(recipe.r[i])) or 0)
  end
  table.insert(flow, { t = time(), f = time(), s = spellID, n = 1, i = recipe.m and recipe.m[1],
    y = recipe.m and recipe.m[2], r = used })
end

-- Record one disenchant's loot, and ask the player to share anything the data didn't predict.
local function RecordDisenchant(itemID)
  local test = testNextDisenchant
  testNextDisenchant = false
  local _, link, quality, level, _, _, _, _, _, _, _, class = GetItemInfo(itemID)
  local rec = TiboCraftProfitDB.disenchant[itemID] or { r = {} }
  TiboCraftProfitDB.disenchant[itemID] = rec
  rec.q, rec.il, rec.c = quality, level, class
  rec.n, rec.seen, rec.build = (rec.n or 0) + 1, time(), Build()

  local _, outcomes = ns.DisenchantValue(itemID)
  local expected = {}
  for _, o in ipairs(outcomes or {}) do expected[o.itemID] = o end
  local surprises, gave = {}, {}
  for slot = 1, GetNumLootItems() do
    local matID = ItemIDFromLink(GetLootSlotLink(slot))
    local count = select(3, GetLootSlotInfo(slot)) or 1
    if matID then
      table.insert(gave, matID)
      table.insert(gave, count)
      local mat = rec.r[matID] or { n = 0, total = 0 }
      rec.r[matID] = mat
      mat.n, mat.total = mat.n + 1, mat.total + count
      mat.min, mat.max = math.min(mat.min or count, count), math.max(mat.max or count, count)
      local o = expected[matID]
      if test then
        table.insert(surprises, count .. "x " .. ns.ItemName(matID))
      elseif (not o or count < o.min or count > o.max) and not mat.flagged then
        mat.flagged = true
        table.insert(surprises, count .. "x " .. ns.ItemName(matID))
      end
    end
  end
  local prices = {}
  for i = 1, #gave, 2 do table.insert(prices, (ns.BuyPrice(gave[i])) or 0) end
  if ns.JobDisenchanted then ns.JobDisenchanted(itemID) end
  table.insert(Flow(), { t = time(), d = itemID, p = (ns.BuyPrice(itemID)) or 0, r = gave, v = prices })
  if #surprises > 0 then
    StaticPopup_Show("TIBOCRAFTPROFIT_DISENCHANT_FOUND", string.format(L["%sTiboCraftProfit: disenchanting %s gave " ..
      "%s, which TiboCraftProfit didn't expect%s.\n\nPlease leave a comment on TiboCraftProfit's CurseForge page " ..
      "with your /tcp export so we can add it."], test and L["(Test) "] or "", link or ns.ItemName(itemID),
      table.concat(surprises, ", "), outcomes and "" or L[" (it didn't know this item could be disenchanted)"]))
  end
end

local function OnLoot()
  local pending = pendingDisenchant
  if not pending or GetTime() - pending.time > 5 then return end
  pendingDisenchant = nil
  local itemID = LootSourceItem() or pending.itemID
  if itemID and not QUEST_DISENCHANTS[itemID] then RecordDisenchant(itemID) end
end

-- Everything recorded, as one line of text players can copy and send us. tools/import_recorded.py
-- reads it. Format: "PROF1" then ";"-separated records:
--   t,spellID,skill,build,seen            trainer recipe
--   m,itemID,price,qty,limited,build,seen merchant item (limited is 1 or 0)
--   d,itemID,quality,itemLevel,class,times,build,seen,mat:n:total:min:max|...  disenchant results
function ns.ExportString()
  local parts = { "PROF1" }
  for spellID, t in pairs(TiboCraftProfitDB.trainer) do
    table.insert(parts, string.format("t,%d,%d,%d,%d", spellID, t.skill, t.build or 0, t.seen or 0))
  end
  for itemID, m in pairs(TiboCraftProfitDB.merchant) do
    table.insert(parts, string.format("m,%d,%s,%d,%d,%d,%d", itemID, tostring(m.price), m.qty or 1,
      m.limited and 1 or 0, m.build or 0, m.seen or 0))
  end
  for itemID, d in pairs(TiboCraftProfitDB.disenchant) do
    local mats = {}
    for matID, m in pairs(d.r) do
      table.insert(mats, string.format("%d:%d:%d:%d:%d", matID, m.n, m.total, m.min, m.max))
    end
    table.insert(parts, string.format("d,%d,%d,%d,%d,%d,%d,%d,%s", itemID, d.q or -1, d.il or -1, d.c or -1,
      d.n, d.build or 0, d.seen or 0, table.concat(mats, "|")))
  end
  return table.concat(parts, ";")
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("TRAINER_SHOW")
frame:RegisterEvent("TRAINER_UPDATE")
frame:RegisterEvent("MERCHANT_SHOW")
frame:RegisterEvent("MERCHANT_UPDATE")
frame:RegisterEvent("PLAYER_LOGIN")
-- Only the player's casts reach the handler, not every unit's nearby. Not tested in game.
if frame.RegisterUnitEvent then
  frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
else
  frame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
end
frame:RegisterEvent("LOOT_READY")
frame:RegisterEvent("LOOT_OPENED")
frame:SetScript("OnEvent", function(_, event, arg1, _, arg3)
  if event == "ADDON_LOADED" then
    if arg1 ~= addonName then return end
    ns.FreshInstall = TiboCraftProfitDB == nil -- no saved data yet; see Changelog.lua
    TiboCraftProfitDB = TiboCraftProfitDB or {}
    TiboCraftProfitDB.version = 1
    TiboCraftProfitDB.trainer = TiboCraftProfitDB.trainer or {}
    TiboCraftProfitDB.merchant = TiboCraftProfitDB.merchant or {}
    TiboCraftProfitDB.disenchant = TiboCraftProfitDB.disenchant or {}
    -- The window's size from before TiboKit drew every Tibo window at one: the kit's, unless it has its own.
    if TiboCraftProfitDB.scale then
      TiboKit.AdoptScale(TiboCraftProfitDB.scale)
      TiboCraftProfitDB.scale = nil
    end
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
    if arg1 == "player" and arg3 == DISENCHANT then
      local clicked = clickedItem and GetTime() - clickedItem.time < 10 and clickedItem.itemID
      pendingDisenchant, clickedItem = { itemID = clicked, time = GetTime() }, nil
    elseif arg1 == "player" and ns.Recipes[arg3] then
      RecordCraft(arg3)
      ns.CooldownCast(arg3)
    end
  elseif event == "PLAYER_LOGIN" then
    Flow() -- stamps when recording began
  elseif event == "LOOT_READY" or event == "LOOT_OPENED" then
    OnLoot()
  elseif event == "TRAINER_SHOW" or event == "TRAINER_UPDATE" then
    ScanTrainer()
  else
    if event == "MERCHANT_SHOW" then ns.NewVendorVisit() end
    ReadMerchant(event == "MERCHANT_SHOW")
  end
end)
