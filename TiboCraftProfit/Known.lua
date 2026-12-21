local addonName, ns = ...

-- Tracks this character's professions, into TiboCraftProfitCharDB (per character):
--   skills[profession] = current skill level
--   known[profession] = { [spellID] = true, ... }  added to each time that profession's window opens
-- A window read only adds recipes (Classic's window filters, e.g. "Have Materials", hide recipes you know); a
-- profession's whole table is dropped when the character no longer has the profession.
-- Supports both the modern C_TradeSkillUI API and Classic's trade skill / craft (Enchanting) APIs.
-- Professions are keyed by the data's English names (ns.ProfessionNames) on an English or Spanish client: what the
-- game gives by skill line ID or in Spanish is turned back into them (ns.Profession, Core.lua).
-- License: GPL-3.0-or-later.

local Profession = ns.Profession

local function RecipesNamed(profession, name)
  local matches = {}
  for spellID, recipe in pairs(ns.Recipes) do
    if recipe.p == profession and recipe.n == name then table.insert(matches, spellID) end
  end
  return matches
end

local function SpellIDFromLink(link)
  return link and tonumber(link:match("enchant:(%d+)") or link:match("spell:(%d+)"))
end

local function Store(profession, spellIDs)
  if not (profession and ns.ProfessionNames[profession]) then return end
  local known = TiboCraftProfitCharDB.known[profession] or {}
  for _, spellID in ipairs(spellIDs) do
    if ns.Recipes[spellID] then known[spellID] = true end
  end
  TiboCraftProfitCharDB.known[profession] = known
  ns.Refresh()
end

local function StoreSkill(profession, rank)
  if profession and rank and ns.ProfessionNames[profession] and TiboCraftProfitCharDB.skills[profession] ~= rank then
    TiboCraftProfitCharDB.skills[profession] = rank
    ns.Refresh()
  end
end

-- Current skill in every profession, from the character's skill list. A collapsed header
-- hides its skills, so only drop professions (e.g. after unlearning) on a complete read.
-- C_SkillInfo first, by skill line ID: Forever's in place of the global skill list (Questie's QuestieCompat.lua says
-- so; not tested in game). An empty list (at login) goes on to the other calls rather than drop every profession.
local function ScanSkills()
  local found, complete = {}, true
  local skillInfo = C_SkillInfo
  local lines = skillInfo and skillInfo.GetNumSkillLines and skillInfo.GetSkillLineInfo and skillInfo.GetNumSkillLines()
    or 0
  if lines > 0 then
    for i = 1, lines do
      local line = skillInfo.GetSkillLineInfo(i)
      if type(line) == "table" then
        if line.isHeader and line.isCollapsed then complete = false end
        local name = not line.isHeader and Profession(line.name, line.skillID)
        if name then found[name] = line.rank end
      end
    end
  elseif GetNumSkillLines and GetSkillLineInfo then
    for i = 1, GetNumSkillLines() do
      local name, isHeader, isExpanded, rank = GetSkillLineInfo(i)
      if isHeader and not isExpanded then complete = false end
      name = not isHeader and Profession(name)
      if name then found[name] = rank end
    end
  elseif GetProfessions and GetProfessionInfo then
    -- By name only: Forever's GetProfessionInfo gives other IDs than the skill lines (SkillUp Forever's Core.lua).
    for _, index in pairs({ GetProfessions() }) do
      local name, _, rank = GetProfessionInfo(index)
      name = Profession(name)
      if name then found[name] = rank end
    end
  else
    return
  end
  if complete then
    for name in pairs(TiboCraftProfitCharDB.skills) do
      if not found[name] then TiboCraftProfitCharDB.skills[name] = nil end
    end
    -- Not on a read that found no profession: the skill list may not be loaded yet, and skills come back on the next
    -- read but known recipes only by opening each profession window again.
    if next(found) then
      for name in pairs(TiboCraftProfitCharDB.known) do
        if not found[name] then TiboCraftProfitCharDB.known[name] = nil end
      end
    end
  end
  for name, rank in pairs(found) do StoreSkill(name, rank) end
  ns.Refresh()
end

-- The game's own materials for a recipe you know, which server hotfixes change before TiboCraftProfit's data does: kept
-- account-wide in TiboCraftProfitDB.liveRecipes[spellID] = { r = { itemID, count, ... }, n = items made } while they differ
-- from the data, and used in its place (recipe.r, recipe.m); recipe.dataR and recipe.dataN keep the data's.
local materialIDs -- Materials(): rebuilt when the game's materials change a recipe
local function UseLive(spellID, live)
  local recipe = ns.Recipes[spellID]
  recipe.dataR = recipe.dataR or recipe.r
  recipe.dataN = recipe.dataN or recipe.m and recipe.m[2]
  recipe.r = live and live.r or recipe.dataR
  if recipe.m then recipe.m = { recipe.m[1], live and live.n or recipe.dataN } end
end

local function SameReagents(a, b)
  if #a ~= #b then return false end
  local counts = {}
  for i = 1, #a, 2 do counts[a[i]] = a[i + 1] end
  for i = 1, #b, 2 do if counts[b[i]] ~= b[i + 1] then return false end end
  return true
end

-- A known recipe's basic materials and the items it makes, from the profession window (C_TradeSkillUI); nil when the
-- game doesn't say.
local BASIC = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic or 1
local function Schematic(spellID)
  local ok, s = pcall(C_TradeSkillUI.GetRecipeSchematic, spellID, false)
  if not (ok and type(s) == "table" and type(s.reagentSlotSchematics) == "table") then return nil end
  local r = {}
  for _, slot in ipairs(s.reagentSlotSchematics) do
    local first = slot.reagents and slot.reagents[1]
    if (slot.reagentType == nil or slot.reagentType == BASIC) and slot.required ~= false and first and first.itemID
      and (slot.quantityRequired or 0) > 0 then
      table.insert(r, first.itemID)
      table.insert(r, slot.quantityRequired)
    end
  end
  local n = s.quantityMin and s.quantityMin > 0 and s.quantityMin == s.quantityMax and s.quantityMin or nil
  return #r > 0 and r or nil, n
end

-- Compares a known recipe with the game's, and uses the game's while they differ. Returns true when that changed.
local function CheckLive(spellID)
  local recipe = ns.Recipes[spellID]
  if not (recipe and C_TradeSkillUI.GetRecipeSchematic) then return false end
  local r, n = Schematic(spellID)
  if not r then return false end
  local dataR, dataN = recipe.dataR or recipe.r, recipe.dataN or recipe.m and recipe.m[2]
  local live = { r = not SameReagents(r, dataR) and r or nil, n = recipe.m and n and n ~= dataN and n or nil }
  if not (live.r or live.n) then live = nil end
  TiboCraftProfitDB.liveRecipes = TiboCraftProfitDB.liveRecipes or {}
  local before = TiboCraftProfitDB.liveRecipes[spellID]
  TiboCraftProfitDB.liveRecipes[spellID] = live
  UseLive(spellID, live)
  return (before ~= nil) ~= (live ~= nil) or before and live and not (SameReagents(before.r or dataR, live.r or dataR)
    and before.n == live.n)
end

local function ScanModern()
  local info = C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
  -- professionID: the skill line, as SkillUp Forever reads it (not tested in game)
  local profession = info and Profession(info.professionName, info.professionID)
  if not profession and C_TradeSkillUI.GetTradeSkillLine then
    profession = Profession((select(2, C_TradeSkillUI.GetTradeSkillLine())))
  end
  local spellIDs = {}
  local changed = false
  for _, recipeID in ipairs(C_TradeSkillUI.GetAllRecipeIDs() or {}) do
    local recipe = C_TradeSkillUI.GetRecipeInfo(recipeID)
    if recipe and recipe.learned then
      table.insert(spellIDs, recipeID)
      changed = CheckLive(recipeID) or changed
    end
  end
  if changed then materialIDs = nil end -- Materials() again
  Store(profession, spellIDs)
  if info then StoreSkill(profession, info.skillLevel) end
end

-- Classic lists recipes by index. Take the spell ID from the recipe link when there is one,
-- otherwise match the name within the profession.
local function ScanClassic(count, info, recipeLink, profession)
  local spellIDs = {}
  for i = 1, count do
    local name, kind = info(i)
    if name and kind ~= "header" and kind ~= "subheader" then
      local spellID = SpellIDFromLink(recipeLink and recipeLink(i))
      if spellID and ns.Recipes[spellID] then
        table.insert(spellIDs, spellID)
      else
        for _, match in ipairs(RecipesNamed(profession, name)) do table.insert(spellIDs, match) end
      end
    end
  end
  Store(profession, spellIDs)
end

local function ScanTradeSkill()
  if C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs then return ScanModern() end
  local skill, rank = GetTradeSkillLine()
  local profession = Profession(skill)
  ScanClassic(GetNumTradeSkills(), GetTradeSkillInfo, GetTradeSkillRecipeLink, profession)
  StoreSkill(profession, rank)
end

local function ScanCraft()
  local skill, rank = GetCraftDisplaySkillLine()
  local profession = Profession(skill)
  ScanClassic(GetNumCrafts(), function(i)
    local name, _, kind = GetCraftInfo(i)
    return name, kind
  end, GetCraftRecipeLink or GetCraftItemLink, profession)
  StoreSkill(profession, rank)
end

-- Open the game's profession window at a recipe this character knows. Returns true if it did.
-- The modern window can be opened directly. Classic's can't (only a spell cast opens it), so
-- there we can only select the recipe in a window that's already open.
local function SelectInClassicWindow(spellID)
  local recipe = ns.Recipes[spellID]
  local windows = {
    { TradeSkillFrame, GetTradeSkillLine, GetNumTradeSkills, GetTradeSkillInfo, GetTradeSkillRecipeLink, "TradeSkillFrame_SetSelection", "TradeSkillFrame_Update" },
    { CraftFrame, GetCraftDisplaySkillLine, GetNumCrafts, GetCraftInfo, GetCraftRecipeLink or GetCraftItemLink, "CraftFrame_SetSelection", "CraftFrame_Update" },
  }
  for _, w in ipairs(windows) do
    local frame, line, count, info, link, select, update = unpack(w)
    if frame and frame:IsShown() and Profession((line())) == recipe.p then
      for i = 1, count() do
        if SpellIDFromLink(link and link(i)) == spellID or info(i) == recipe.n then
          _G[select](i)
          if _G[update] then _G[update]() end
          return true
        end
      end
    end
  end
  return false
end

-- Opens a recipe in its profession's window: whether it could and, when the player can do something about it, why not.
function ns.OpenRecipe(spellID)
  if not ns.IsKnown(spellID) then return false end
  if C_TradeSkillUI and C_TradeSkillUI.OpenRecipe then
    C_TradeSkillUI.OpenRecipe(spellID)
    return true
  end
  if SelectInClassicWindow(spellID) then return true end
  return false, string.format(ns.L["Open your %s window first, then click the recipe again."],
    ns.ProfessionText(ns.Recipes[spellID].p))
end

-- Current skill level, or nil if this character doesn't have the profession (or we haven't read it).
function ns.SkillLevel(profession)
  return TiboCraftProfitCharDB and TiboCraftProfitCharDB.skills[profession]
end

-- The character's professions whose window TiboCraftProfit hasn't read yet, sorted: their recipes aren't known until then.
function ns.UnreadProfessions()
  local list = {}
  for name in pairs(TiboCraftProfitCharDB and TiboCraftProfitCharDB.skills or {}) do
    if not TiboCraftProfitCharDB.known[name] then table.insert(list, name) end
  end
  table.sort(list)
  return list
end

-- true if known, false if the profession has been scanned and it isn't there, nil if we can't tell.
function ns.IsKnown(spellID)
  if IsPlayerSpell and IsPlayerSpell(spellID) then return true end
  local recipe = ns.Recipes[spellID]
  local known = TiboCraftProfitCharDB and TiboCraftProfitCharDB.known[recipe.p]
  if known then return known[spellID] == true end
  return nil
end

-- Every character's professions and materials, account-wide, so the window can show what your other characters
-- craft and hold: TiboCraftProfitDB.characters["realm-faction"][name] = { skills, known, items }. skills and known are
-- TiboCraftProfitCharDB's own tables (linked at login); items[itemID] = { bags, bank } counts each material, the bank as of
-- the last bank visit. Characters on another realm or faction aren't listed: they can't trade or mail. Entries can
-- also have class and rested, from when TiboCraftProfit kept rested XP: TiboKit's /tibo rested imports them, so they stay.
local function Characters()
  TiboCraftProfitDB.characters = TiboCraftProfitDB.characters or {}
  local key = (GetRealmName() or "") .. "-" .. (UnitFactionGroup("player") or "")
  TiboCraftProfitDB.characters[key] = TiboCraftProfitDB.characters[key] or {}
  return TiboCraftProfitDB.characters[key]
end
local myName
local function Me() return Characters()[myName] end

-- Your other characters on this realm and faction: { [name] = entry }.
function ns.OtherCharacters()
  local others = {}
  if not (TiboCraftProfitDB and myName) then return others end
  for name, entry in pairs(Characters()) do if name ~= myName then others[name] = entry end end
  return others
end

-- Every character on this realm and faction, this one included: { [name] = entry }; and this one's name.
function ns.AllCharacters() return TiboCraftProfitDB and myName and Characters() or {} end
function ns.MyName() return myName end

-- The other character who knows a recipe this one doesn't, and their skill in its profession; nil if none
-- (the highest skill when several do).
function ns.KnownByOther(spellID)
  local recipe, who, skill = ns.Recipes[spellID], nil, nil
  for name, entry in pairs(ns.OtherCharacters()) do
    local known = entry.known and entry.known[recipe.p]
    local level = entry.skills and entry.skills[recipe.p]
    if known and known[spellID] and (not who or (level or 0) > (skill or 0)) then who, skill = name, level end
  end
  return who, skill
end

-- Whether this character or, with `any`, another one has a profession.
function ns.HasProfession(profession, any)
  if ns.SkillLevel(profession) then return true end
  if not any then return false end
  for _, entry in pairs(ns.OtherCharacters()) do
    if entry.skills and entry.skills[profession] then return true end
  end
  return false
end

-- Materials (anything a recipe uses), the items whose counts are kept (materialIDs, declared above).
local function Materials()
  if not materialIDs then
    materialIDs = {}
    for _, recipe in pairs(ns.Recipes) do
      for i = 1, #recipe.r, 2 do materialIDs[recipe.r[i]] = true end
    end
  end
  return materialIDs
end

-- How many of an item are in the bags, or with `bank` in the bank too; 0 when the game won't say (a secret value).
-- C_Item's first: Forever has no global GetItemCount.
local GetCount = C_Item and C_Item.GetItemCount or GetItemCount
local function Count(itemID, bank)
  if not GetCount then return 0 end
  local ok, count = pcall(GetCount, itemID, bank or false)
  return ok and not (issecretvalue and issecretvalue(count)) and type(count) == "number" and count or 0
end

-- Counts this character's materials in its bags, and with `bank` (while it's open) in its bank too.
local function ScanItems(bank)
  local me = Me()
  if not (me and GetCount) then return end
  local items = {}
  for itemID in pairs(Materials()) do
    local bags = Count(itemID)
    local old = me.items and me.items[itemID]
    local inBank = bank and math.max(0, Count(itemID, true) - bags) or old and old[2] or 0
    if bags > 0 or inBank > 0 then items[itemID] = { bags, inBank } end
  end
  me.items = items
end

-- What ns.Owned takes from the inventory addon (TiboHub.Inventory, the "inventory" integration) in place of
-- TiboCraftProfit's own record: the total and { [name] = count } of the places the settings name, this character's
-- bags and bank and, with countAlts, the same of the other characters on this realm and faction. Its mail, auctions
-- and what a character wears are left out: TiboCraftProfit never counted them, and no setting says to. nil, so the
-- whole count is the own record's, without the addon, switched off, while it loads or fails, and when it can't give
-- what a setting on asks (a place it doesn't count, the other characters' faction): one count never mixes the two.
-- Its OnChange redraws; asked on each count until it answers true.
local Inventory, inventoryFollowed = TiboHub.Inventory, false
local SAME_REALM_AND_FACTION = { realm = true, faction = true }
local function OwnedFromInventory(itemID)
  if not ns.Uses("inventory") then return nil end
  if not inventoryFollowed then
    local ok, will = pcall(Inventory.OnChange, addonName, function() ns.Refresh() end)
    inventoryFollowed = ok and will or false
  end
  local bags, bank = TiboCraftProfitDB.countBags ~= false, TiboCraftProfitDB.countBank ~= false
  local alts = TiboCraftProfitDB.countAlts ~= false
  local ok, total, characters, places = pcall(Inventory.Count, itemID, alts and SAME_REALM_AND_FACTION or nil)
  if not (ok and total and type(characters) == "table" and type(places) == "table") then return nil end
  if (bags and not places.bags) or (bank and not places.bank) then return nil end
  local sum, by = 0, {}
  for _, c in ipairs(characters) do
    local count = (c.me or alts) and (bags and c.bags or 0) + (bank and c.bank or 0) or 0
    if count > 0 then sum, by[c.name] = sum + count, (by[c.name] or 0) + count end
  end
  return sum, by
end

-- How many of an item you hold: the total, and { [name] = count } by character (this one live from its bags); from
-- the inventory addon when it can give them (OwnedFromInventory).
-- Options can leave out the bags, the banks or the other characters (TiboCraftProfitDB.countBags, countBank, countAlts: false).
function ns.Owned(itemID)
  local fromAddon, byAddon = OwnedFromInventory(itemID)
  if fromAddon then return fromAddon, byAddon end
  local total, by = 0, {}
  local function Add(name, count)
    if count > 0 then total, by[name] = total + count, (by[name] or 0) + count end
  end
  local bags, bank = TiboCraftProfitDB.countBags ~= false, TiboCraftProfitDB.countBank ~= false
  local me = myName and Me()
  if me then
    Add(myName, bags and Count(itemID) or 0)
    Add(myName, bank and me.items and me.items[itemID] and me.items[itemID][2] or 0)
  end
  for name, entry in pairs(TiboCraftProfitDB.countAlts ~= false and ns.OtherCharacters() or {}) do
    local counts = entry.items and entry.items[itemID]
    if counts then Add(name, (bags and counts[1] or 0) + (bank and counts[2] or 0)) end
  end
  return total, by
end

-- Favorite recipes, per character: TiboCraftProfitCharDB.favorites[spellID] = true.
function ns.IsFavorite(spellID)
  return TiboCraftProfitCharDB and TiboCraftProfitCharDB.favorites and TiboCraftProfitCharDB.favorites[spellID] or false
end

function ns.ToggleFavorite(spellID)
  TiboCraftProfitCharDB.favorites[spellID] = not ns.IsFavorite(spellID) or nil
  ns.Refresh()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("SKILL_LINES_CHANGED")
frame:RegisterEvent("PLAYER_LOGOUT")
for _, event in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_LIST_UPDATE", "CRAFT_SHOW", "CRAFT_UPDATE",
  "BANKFRAME_OPENED", "BANKFRAME_CLOSED" }) do
  pcall(frame.RegisterEvent, frame, event) -- not every client has every event
end
frame:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" then
    if arg1 ~= addonName then return end
    TiboCraftProfitCharDB = TiboCraftProfitCharDB or {}
    TiboCraftProfitCharDB.known = TiboCraftProfitCharDB.known or {}
    TiboCraftProfitCharDB.skills = TiboCraftProfitCharDB.skills or {}
    TiboCraftProfitCharDB.favorites = TiboCraftProfitCharDB.favorites or {}
    for spellID, live in pairs(TiboCraftProfitDB.liveRecipes or {}) do
      if ns.Recipes[spellID] then UseLive(spellID, live) end
    end
    -- Gear gains an older version's Upgrades tab kept in each character's entry, read no more: they can be large.
    for _, characters in pairs(TiboCraftProfitDB.characters or {}) do
      for _, entry in pairs(characters) do
        entry.gearGains, entry.gearScanned, entry.craftedGains, entry.craftedScanned = nil, nil, nil, nil
      end
    end
  elseif event == "PLAYER_LOGIN" then
    myName = GetUnitName and GetUnitName("player") or UnitName("player")
    local me = Characters()[myName] or {}
    Characters()[myName] = me
    me.skills, me.known = TiboCraftProfitCharDB.skills, TiboCraftProfitCharDB.known
    ScanSkills()
    ScanItems()
  elseif event == "PLAYER_LOGOUT" then
    ScanItems() -- the bags as you leave, for your other characters
  elseif event == "BANKFRAME_OPENED" or event == "BANKFRAME_CLOSED" then -- closing: after what you moved
    ScanItems(true)
  elseif event == "SKILL_LINES_CHANGED" then
    ScanSkills()
  elseif event == "CRAFT_SHOW" or event == "CRAFT_UPDATE" then
    ScanCraft()
  else
    ScanTradeSkill()
  end
end)
