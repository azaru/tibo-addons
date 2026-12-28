-- The lab's data, read from this machine's game folder and never written: what the addons there saved, as plain tables.
--   Read.Saved(path)            the globals a saved variables file sets (run with no functions at hand)
--   Read.Prices(path, market)   Auctionator's price history: { [key] = { low = { [day] = copper }, high, listed } }, the
--                               key an item ID (number) or gear's "gr:<itemID>:<item level>"; its days, sorted; the market's name
--   Read.Region(path)           TradeSkillMaster's desktop app: { [itemID] = { perDay (units sold a day per auction house),
--                               rate (share of auctions that sell), price (what one sells for) } }. Today's: it keeps no
--                               history. Second, the region's name ("Forever-EU")
--   Read.Pace(path, market)     AHledger's units sold a day on a market ("forever/pvp/horde/eu"), by item ID. Today's too
--   Read.Ledger(path, addon)    Journalator's archive: { sold = { { t, name, count, money } }, back = { { name, count } } }
--   Read.Addon(root)            TiboCraftProfit's own data: Recipes, Items, NoVendor, Disenchant, Conversions
--   Read.Known(path)            { [spellID] = true }: what any of the player's characters knows
-- A day is Auctionator's: days since 2020-01-01. License: GPL-3.0-or-later.
local Read = {}

function Read.Saved(path)
  local env = {}
  local chunk = assert(loadfile(path))
  setfenv(chunk, env)
  chunk()
  return env
end

-- One CBOR value of `s` at `i` (what the client's C_EncodingUtil.SerializeCBOR writes): it, and where the next starts.
local function Cbor(s, i)
  local first = s:byte(i)
  local major, info = math.floor(first / 32), first % 32
  i = i + 1
  local n = info
  if info >= 24 and info <= 27 then
    local size = 2 ^ (info - 24)
    if major == 7 and info > 24 then -- a float
      local bytes = s:sub(i, i + size - 1)
      local ffi = require("ffi")
      if size == 2 then
        local v = bytes:byte(1) * 256 + bytes:byte(2)
        local sign, exp, frac = v >= 32768 and -1 or 1, math.floor(v / 1024) % 32, v % 1024
        return sign * (exp == 0 and frac * 2 ^ -24 or (1 + frac / 1024) * 2 ^ (exp - 15)), i + 2
      end
      local holder = ffi.new(size == 4 and "float[1]" or "double[1]")
      ffi.copy(holder, bytes:reverse(), size)
      return tonumber(holder[0]), i + size
    end
    n = 0
    for at = i, i + size - 1 do n = n * 256 + s:byte(at) end
    i = i + size
  end
  local open = info == 31 -- (no length given: up to a break, 0xFF)
  if major == 0 then return n, i end
  if major == 1 then return -1 - n, i end
  if major == 2 or major == 3 then
    if not open then return s:sub(i, i + n - 1), i + n end
    local parts = {}
    while s:byte(i) ~= 255 do parts[#parts + 1], i = Cbor(s, i) end
    return table.concat(parts), i + 1
  end
  if major == 4 or major == 5 then
    local t, count = {}, 0
    while open and s:byte(i) ~= 255 or not open and count < n do
      local key = count + 1
      if major == 5 then key, i = Cbor(s, i) end
      t[key], i = Cbor(s, i)
      count = count + 1
    end
    return t, open and i + 1 or i
  end
  if major == 6 then return Cbor(s, i) end
  if info == 20 or info == 21 then return info == 21, i end
  return nil, i
end
Read.Cbor = Cbor

-- Of a price history's entry (h the day's highest lowest price, l its lowest, only when they differ, a how many were
-- listed; days as text or numbers), the lab's shape.
local function Entry(e)
  local entry = { low = {}, high = {}, listed = {} }
  for day, price in pairs(e.h or {}) do
    local d = tonumber(day)
    entry.high[d] = math.max(price, entry.high[d] or 0)
    entry.low[d] = math.min(entry.low[d] or price, price, (e.l or {})[day] or price)
  end
  for day, count in pairs(e.a or {}) do entry.listed[tonumber(day)] = math.max(count, entry.listed[tonumber(day)] or 0) end
  return entry
end

function Read.Prices(path, market)
  local db = assert(Read.Saved(path).AUCTIONATOR_PRICE_DATABASE, "no Auctionator prices in " .. path)
  local best
  for name, items in pairs(db) do -- (the market asked for, else the one with most prices)
    if type(items) == "table" and (not market or name == market) then
      local size = 0
      for _, v in pairs(items) do size = size + (type(v) == "string" and #v or 200) end
      if not best or size > best.size then best = { name = name, items = items, size = size } end
    end
  end
  assert(best, "no market " .. tostring(market) .. " in Auctionator's prices")
  local prices, seen = {}, {}
  local function Take(items)
    for key, e in pairs(items) do
      if type(e) == "table" and type(e.h) == "table" then
        local entry = Entry(e)
        prices[tonumber(key) or key] = entry
        for day in pairs(entry.high) do seen[day] = (seen[day] or 0) + 1 end
      end
    end
  end
  for _, v in pairs(best.items) do if type(v) == "string" then Take((Cbor(v, 1))) end end
  Take(best.items)
  -- (a day with a few items is a search or two, no scan)
  local most, days = 0, {}
  for _, count in pairs(seen) do most = math.max(most, count) end
  for day, count in pairs(seen) do if count >= most / 5 then days[#days + 1] = day end end
  table.sort(days)
  return prices, days, best.name
end

function Read.Region(path)
  local file = io.open(path, "rb")
  if not file then return nil end
  local text, region = file:read("*a"), {}
  file:close()
  local name, data = text:match('LoadData%("AUCTIONDB_REGION_SALE","([^"]+)",(%b[])')
  if not data then return nil end
  -- (numbers in base 32, the last two times 1000)
  for id, price, perDay, rate in data:gmatch("{(%d+),(%w+),(%w+),(%w+)}") do
    region[tonumber(id)] = { perDay = tonumber(perDay, 32) / 1000, rate = tonumber(rate, 32) / 1000, price = tonumber(price, 32) }
  end
  if next(region) then return region, name end
end

function Read.Pace(path, market)
  local file, pace = io.open(path), {}
  if not file then return nil end
  local text = file:read("*a")
  file:close()
  local at = text:find('AHledgerData["' .. market .. '"]', 1, true)
  local rows = at and text:match("%[==%[(.-)%]==%]", at)
  if not rows then return nil end
  for row in rows:gmatch("[^\n;]+") do
    local id, sold = row:match("^(%d+):%d*:%d*:%d*:%d*:%d*:%d*:%d*:(%d+)")
    if id then pace[tonumber(id)] = tonumber(sold) / 10 end
  end
  return pace
end

-- Journalator keeps its archive packed; it is unpacked with the libraries that come with it.
function Read.Ledger(path, addon)
  local ok, saved = pcall(Read.Saved, path)
  local archive = ok and saved.JOURNALATOR_ARCHIVE
  if type(archive) ~= "table" then return nil end
  local env = setmetatable({ strmatch = string.match, debugstack = function() return "" end }, { __index = _G })
  env._G = env
  local list = io.popen('find "' .. addon .. '" -name "LibStub.lua" -o -name "LibDeflate.lua" -o -name "LibSerialize.lua"')
  local files = {}
  for file in list:lines() do files[#files + 1] = file end
  list:close()
  table.sort(files, function(a, b)
    local x, y = a:find("LibStub%.lua$") ~= nil, b:find("LibStub%.lua$") ~= nil
    if x ~= y then return x end
    return a < b
  end)
  for _, file in ipairs(files) do
    local chunk = assert(loadfile(file))
    setfenv(chunk, env)
    chunk("Journalator", {})
  end
  local Stub = env.LibStub
  if not Stub then return nil end
  local Deflate, Serialize = Stub("LibDeflate"), Stub("LibSerialize")
  local ledger = { sold = {}, back = {} }
  for _, store in pairs(archive.stores or {}) do
    for _, part in pairs(type(store) == "table" and store or {}) do
      local packed = type(part) == "table" and type(part.data) == "string" and Deflate:DecodeForPrint(part.data)
      local text = packed and Deflate:DecompressDeflate(packed)
      local fine, logs = false, nil
      if text then fine, logs = Serialize:Deserialize(text) end
      if fine and type(logs) == "table" then
        for _, e in ipairs(logs.Invoices or {}) do
          if e.invoiceType == "seller" then
            table.insert(ledger.sold, { t = e.time, name = e.itemName, count = e.count or 1, money = e.value or 0 })
          end
        end
        for _, e in ipairs(logs.Failures or {}) do table.insert(ledger.back, { name = e.itemName, count = e.count or 1 }) end
      end
    end
  end
  return ledger
end

function Read.Addon(root)
  local ns = {}
  for _, name in ipairs({ "Items", "Recipes", "Disenchant" }) do
    assert(loadfile(root .. "/Data/" .. name .. ".lua"))("TiboCraftProfit", ns)
  end
  local file = assert(io.open(root .. "/Trades.lua"))
  local list = file:read("*a"):match("ns%.Conversions = (%b{})")
  file:close()
  ns.Conversions = assert(loadstring("return " .. assert(list, "Trades.lua's conversions moved")))()
  return ns
end

function Read.Known(path)
  local db, known = Read.Saved(path).TiboCraftProfitDB or {}, {}
  for _, realm in pairs(db.characters or {}) do
    for _, character in pairs(realm) do
      for _, spells in pairs(character.known or {}) do
        for spellID in pairs(spells) do known[spellID] = true end
      end
    end
  end
  return known
end

return Read
