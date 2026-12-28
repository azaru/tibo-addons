local addonName, ns = ...

-- What waits in the mailbox: what you just bought at the auction house (which arrives by mail), and everything attached
-- to your mail as of your last visit, so that a shopping list doesn't ask for it again. In each character's entry
-- (ns.AllCharacters): mail = { [itemID] = count }. A visit counts it again whole; mail to pay for (COD) is left out.
-- And how long you posted each item for, the last time: TiboCraftProfitDB.postHours = { [itemID] = hours }, for
-- ns.AuctionHours: once that is over, what neither sold nor came back by the ledger waits in the mail too.
-- And each character's auctions as the game's Auctions tab last had them, in its entry: auctions = { t (when), list = {
-- { itemID, n, sold (true: its gold is on its way by mail), ends (when it runs out or that mail arrives; nil: not known) } } }.
-- Not tested in game.
-- License: GPL-3.0-or-later.

local ATTACHMENTS = ATTACHMENTS_MAX_RECEIVE or 16

local function Me() return ns.MyName() and ns.AllCharacters()[ns.MyName()] end
local function Changed()
  if ns.RefreshJobs then ns.RefreshJobs() end
  ns.Refresh()
end

-- How many of an item are in the mail: the total, and { [name] = count } by character. Counted as what the bags hold is
-- (Options: TiboCraftProfitDB.countBags and countAlts), being on its way there.
function ns.InMail(itemID)
  local total, by = 0, {}
  if TiboCraftProfitDB.countBags == false then return total, by end
  local function Add(name, entry)
    local count = entry and entry.mail and entry.mail[itemID] or 0
    if count > 0 then total, by[name] = total + count, count end
  end
  if Me() then Add(ns.MyName(), Me()) end
  for name, entry in pairs(TiboCraftProfitDB.countAlts ~= false and ns.OtherCharacters() or {}) do Add(name, entry) end
  return total, by
end

-- How many of an item you hold (ns.Owned) or have in the mail, and that as text: "Tester 20, 5 in the mail".
function ns.Holding(itemID)
  local owned, by = ns.Owned(itemID)
  local mailed = ns.InMail(itemID)
  local text = ns.OwnedBy(by)
  if mailed > 0 then text = (text ~= "" and text .. ", " or "") .. string.format(ns.L["%d in the mail"], mailed) end
  return owned + mailed, text
end

local function Bought(itemID, count)
  local me = Me()
  if not (me and itemID and count) then return end
  me.mail = me.mail or {}
  me.mail[itemID] = (me.mail[itemID] or 0) + count
  Changed()
end

local function ScanInbox()
  local me = Me()
  if not (me and GetInboxNumItems and GetInboxItem and GetInboxHeaderInfo) then return end
  local shown, all = GetInboxNumItems()
  local mail = {}
  for i = 1, shown or 0 do
    local _, _, _, _, _, cod, _, attached = GetInboxHeaderInfo(i)
    for at = 1, attached and (cod or 0) == 0 and ATTACHMENTS or 0 do
      local _, itemID, _, count = GetInboxItem(i, at)
      if itemID then mail[itemID] = (mail[itemID] or 0) + (count or 1) end
    end
  end
  -- (a full mailbox shows only its first letters: what was known of the rest stays)
  if (all or 0) > (shown or 0) then
    for itemID, count in pairs(me.mail or {}) do mail[itemID] = math.max(mail[itemID] or 0, count) end
  end
  me.mail = mail
  Changed()
end

-- What is being bought: the commodity asked for, and each auction by its ID, until the game says it went through.
local commodity, auctions = nil, {}
if hooksecurefunc and C_AuctionHouse then
  if C_AuctionHouse.ConfirmCommoditiesPurchase then
    hooksecurefunc(C_AuctionHouse, "ConfirmCommoditiesPurchase", function(itemID, count)
      commodity = { itemID = itemID, count = count }
    end)
  end
  if C_AuctionHouse.PlaceBid and C_AuctionHouse.GetAuctionInfoByID then
    hooksecurefunc(C_AuctionHouse, "PlaceBid", function(auctionID)
      local ok, info = pcall(C_AuctionHouse.GetAuctionInfoByID, auctionID)
      local itemID = ok and info and info.itemKey and info.itemKey.itemID
      if itemID then auctions[auctionID] = { itemID = itemID, count = info.quantity or 1 } end
    end)
  end
end

-- The game's durations, in the hours the Forever client runs them for (as in TiboHub's Auctionator provider).
local HOURS = { 2, 8, 24 }
for _, post in ipairs(hooksecurefunc and C_AuctionHouse and { "PostItem", "PostCommodity" } or {}) do
  if C_AuctionHouse[post] then
    hooksecurefunc(C_AuctionHouse, post, function(location, duration)
      local ok, itemID = pcall(function() return C_Item.GetItemID(location) end)
      if not (ok and itemID and HOURS[duration]) then return end
      TiboCraftProfitDB.postHours = TiboCraftProfitDB.postHours or {}
      TiboCraftProfitDB.postHours[itemID] = HOURS[duration]
    end)
  end
end

-- Your auctions, whenever the game has loaded them (the Auctions tab does, and so do other addons). A list with more to
-- load says nothing of what it lacks. Not tested in game: that a sold one's time left is its mail's, taken so only
-- when it's no longer than such a mail takes.
local MAIL_SECONDS = 3600
local function ScanAuctions()
  local me, house = Me(), C_AuctionHouse
  if not (me and house and house.GetNumOwnedAuctions and house.GetOwnedAuctionInfo) then return end
  if house.HasFullOwnedAuctionResults and not house.HasFullOwnedAuctionResults() then return end
  local SOLD = Enum and Enum.AuctionStatus and Enum.AuctionStatus.Sold or 1
  local now, list = time(), {}
  for i = 1, house.GetNumOwnedAuctions() or 0 do
    local info = house.GetOwnedAuctionInfo(i)
    local itemID = info and info.itemKey and info.itemKey.itemID
    if itemID then
      local sold, left = info.status == SOLD or nil, info.timeLeftSeconds
      if sold and left and left > MAIL_SECONDS then left = nil end
      table.insert(list, { itemID = itemID, n = info.quantity or 1, sold = sold, ends = left and now + left })
    end
  end
  me.auctions = { t = now, list = list }
  if ns.RefreshJobs then ns.RefreshJobs() end
end

-- A character's auctions of an item as last seen, by now: { t (when they were seen), on (how many are still up), sold (how
-- many sold whose mail hasn't arrived), arrives (when the last of those does; nil: not known), came (how many sold whose
-- mail has, taken or not), unsold (how many hadn't sold then, up or over by now) }. nil: never seen.
function ns.AuctionsSeen(itemID, who)
  local entry = ns.AllCharacters()[who]
  local seen, now = entry and entry.auctions, time()
  if not seen then return nil end
  local out, unknown = { t = seen.t, on = 0, sold = 0, came = 0, unsold = 0 }, false
  for _, a in ipairs(seen.list) do
    local ends = a.ends or seen.t + (a.sold and MAIL_SECONDS or ns.AuctionHours(itemID) * 3600)
    if a.itemID == itemID then
      if not a.sold then out.unsold = out.unsold + a.n end
      if ends <= now then
        if a.sold then out.came = out.came + a.n end
      elseif a.sold then
        out.sold, out.arrives, unknown = out.sold + a.n, math.max(out.arrives or 0, ends), unknown or not a.ends
      else
        out.on = out.on + a.n
      end
    end
  end
  if unknown then out.arrives = nil end
  return out
end

local atMailbox = false -- (away from it the inbox read is an old one)
local frame = CreateFrame("Frame")
for _, event in ipairs({ "MAIL_SHOW", "MAIL_CLOSED", "MAIL_INBOX_UPDATE", "COMMODITY_PURCHASE_SUCCEEDED", "COMMODITY_PURCHASE_FAILED",
  "AUCTION_HOUSE_PURCHASE_COMPLETED", "OWNED_AUCTIONS_UPDATED" }) do
  pcall(frame.RegisterEvent, frame, event) -- not every client has every event
end
frame:SetScript("OnEvent", function(_, event, auctionID)
  if event == "MAIL_SHOW" or event == "MAIL_CLOSED" then
    atMailbox = event == "MAIL_SHOW"
  elseif event == "MAIL_INBOX_UPDATE" then
    if atMailbox then ScanInbox() end
  elseif event == "OWNED_AUCTIONS_UPDATED" then
    ScanAuctions()
  elseif event == "AUCTION_HOUSE_PURCHASE_COMPLETED" then -- (a bid that buys nothing yet doesn't fire it)
    local bought = auctions[auctionID]
    auctions[auctionID] = nil
    if bought then Bought(bought.itemID, bought.count) end
  else
    local bought = commodity
    commodity = nil
    if bought and event == "COMMODITY_PURCHASE_SUCCEEDED" then Bought(bought.itemID, bought.count) end
  end
end)
