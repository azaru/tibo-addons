local addonName, ns = ...

-- Tracks this character's professions, into TiboCraftProfitCharDB (per character):
--   skills[profession] = current skill level
--   known[profession] = { [spellID] = true, ... }  added to each time that profession's window opens
--   cooldowns[key] = when a cooldown is over (time()), 0 when it was ready; key as ns.Cooldown gives it, none until
--     its profession's window opens or it's cast
-- and, in its entry of TiboCraftProfitDB.characters, level (its character level) and special ({ [spell ID] = true }, the
-- specializations it has), for the others to know.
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

-- The professions whose few recipes are read as the spells they are, with no window to open: Herbalism's is called
-- Gardening, and a gatherer may never open one. Not tested in game.
local BY_SPELL = { Poisons = true, Fishing = true, Herbalism = true, Skinning = true }
local function ScanSpells(profession)
  local spellIDs = {}
  for spellID, recipe in pairs(ns.Recipes) do
    if recipe.p == profession and IsPlayerSpell(spellID) then table.insert(spellIDs, spellID) end
  end
  Store(profession, spellIDs)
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
  for name, rank in pairs(found) do
    StoreSkill(name, rank)
    if BY_SPELL[name] and IsPlayerSpell then ScanSpells(name) end
  end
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

-- Whether a recipe's cooldown is over: "ready", "waiting" and the seconds left, or nil when not known, as for a
-- recipe this character doesn't know. `who`: another character's, as last read on it.
function ns.CooldownState(spellID, who)
  local char = TiboCraftProfitCharDB
  if who and who ~= ns.MyName() then char = ns.OtherCharacters()[who]
  elseif not ns.IsKnown(spellID) then return nil end
  local _, key = ns.Cooldown(spellID)
  local over = key and char and char.cooldowns and char.cooldowns[key]
  if not over then return nil end
  local left = over - time()
  if left > 0 then return "waiting", left end
  return "ready"
end

-- The game's seconds left of a recipe's cooldown, 0 when ready; nil when it doesn't say. Read as TradeSkillMaster does
-- on this client, for recipes of the open profession window: with it closed, no answer could pass for ready. Not
-- tested in game (/tcp debug shows what it gave).
local function CooldownLeft(spellID)
  if not C_TradeSkillUI.GetRecipeCooldown then return nil end
  local ok, left, _, charges, most = pcall(C_TradeSkillUI.GetRecipeCooldown, spellID)
  if not ok then return nil end
  for _, value in pairs({ left, charges, most }) do
    if issecretvalue and issecretvalue(value) then return nil end
  end
  if type(most) == "number" and most > 0 and type(charges) == "number" and charges > 0 then return 0 end
  return type(left) == "number" and left or 0
end

local castAt = {} -- cooldown key -> time() of its last cast this session
-- A craft was cast: its cooldown starts, by the data's length until the window is read again.
function ns.CooldownCast(spellID)
  local seconds, key = ns.Cooldown(spellID)
  if not key then return end
  castAt[key] = time()
  TiboCraftProfitCharDB.cooldowns[key] = time() + seconds
  ns.Refresh()
end

-- Keeps what the window says of the cooldowns of its known recipes, the longest of those sharing one (none of
-- them when the game doesn't say one's). Just after a cast the window may still say ready.
local CAST_LAG = 10
local function StoreCooldowns(spellIDs)
  local longest, unread = {}, {}
  for _, spellID in ipairs(spellIDs) do
    local _, key = ns.Cooldown(spellID)
    local left = key and CooldownLeft(spellID)
    if left then longest[key] = math.max(longest[key] or 0, left) elseif key then unread[key] = true end
  end
  for key, left in pairs(longest) do
    if unread[key] then -- (what was kept stays)
    elseif left > 0 then
      TiboCraftProfitCharDB.cooldowns[key] = time() + left
    elseif not castAt[key] or time() - castAt[key] > CAST_LAG then
      TiboCraftProfitCharDB.cooldowns[key] = 0
    end
  end
end

-- For /tcp debug: each known recipe with a cooldown, what the game answers now and what is kept.
function ns.CooldownDebug()
  local lines = {}
  for spellID, recipe in pairs(ns.Recipes) do
    if recipe.cd and ns.IsKnown(spellID) then
      local answer = "not asked"
      if C_TradeSkillUI and C_TradeSkillUI.GetRecipeCooldown then
        local values = { pcall(C_TradeSkillUI.GetRecipeCooldown, spellID) }
        for i = 1, 5 do
          values[i] = issecretvalue and issecretvalue(values[i]) and "secret" or tostring(values[i])
        end
        answer = table.concat(values, " ", 2, 5)
      end
      local state, left = ns.CooldownState(spellID)
      table.insert(lines, string.format("%s (%d): game %s; kept %s%s", recipe.n, spellID, answer, state or "nothing",
        left and " " .. left .. " s" or ""))
    end
  end
  table.sort(lines)
  return lines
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
  StoreCooldowns(spellIDs)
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
-- craft and hold: TiboCraftProfitDB.characters["realm-faction"][name] = { skills, known, cooldowns, items }. The first three
-- are TiboCraftProfitCharDB's own tables (linked at login); items[itemID] = { bags, bank } counts each material, the bank as of
-- the last bank visit. Characters on another realm or faction aren't listed: they can't trade or mail. Entries can
-- also have farm (Farm.lua), forSale (Trades.lua), mail and auctions (Mail.lua), and class and rested, from when TiboCraftProfit kept rested XP:
-- nothing reads those two now.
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

-- The recipes only one specialization learns, by the spell that marks it: taught by its trainers alone, or by a pattern
-- that asks for it (the client's ItemSparse). Whoever knows one of them has it.
local SPECIALTIES = {
  [9787] = { -- Weaponsmith
    10003, 10007, 10011, 10015, 15292, 15294, 16995, 23638, 23639 },
  [9788] = { -- Armorsmith
    9954, 9974, 15296, 16655, 16660, 16667, 16724, 16729, 16741, 16742, 16744, 16745, 20872, 20873, 20874,
    20876, 23636, 23637, 24399, 27829, 461651, 461667, 461671, 461735, 461737, 461739 },
  [10656] = { -- Dragonscale
    10619, 10650, 19050, 19054, 19060, 19077, 19085, 19089, 19094, 19107, 20855, 22926, 23708, 24654, 24655,
    461645, 461649, 461653, 461655, 461657, 461659, 461673, 461677, 461720 },
  [10658] = { -- Elemental
    10630, 10632, 16661, 16746, 19059, 19061, 19067, 19076, 19078, 19079, 19090, 19095, 19101, 20854, 22928,
    23710, 26279, 461661, 461663, 461665, 461690 },
  [10660] = { -- Tribal
    10621, 16650, 16728, 19053, 19062, 19063, 19066, 19068, 19073, 19074, 19080, 19081, 19084, 19086, 19087,
    19097, 19104, 20853, 22927, 23709, 461722, 461724 },
  [17039] = { -- Master Swordsmith
    16978, 16985, 16990, 16992, 20890, 23652, 27832, 461669, 461730, 461743 },
  [17040] = { -- Master Hammersmith
    16973, 16983, 16988, 16993, 23650, 27830, 461647, 461733 },
  [17041] = { -- Master Axesmith
    16970, 16991, 16994, 20897, 23653, 461675 },
  [20219] = { -- Gnomish
    12759, 12897, 12899, 12902, 12903, 12905, 12906, 12907, 23096, 23129 },
  [20222] = { -- Goblin
    8895, 12715, 12716, 12717, 12718, 12754, 12755, 12758, 12760, 12908, 23078 },
}
local specialtyOf = {}
for special, spells in pairs(SPECIALTIES) do for _, spellID in ipairs(spells) do specialtyOf[spellID] = special end end

-- Whether a character can learn a recipe as far as its specialization goes: false too when it isn't known to have it.
function ns.HasSpecialty(spellID, name)
  local special, entry = specialtyOf[spellID], Characters()[name]
  if not special then return true end
  if entry and entry.special and entry.special[special] then return true end
  for known in pairs(entry and entry.known and entry.known[ns.Recipes[spellID].p] or {}) do
    if specialtyOf[known] == special then return true end
  end
  return false
end

-- The character level a profession's skill asks for past each rank: { skill, level }. Classic's; not tested in game.
local RANKS = { { 225, 35 }, { 150, 20 }, { 75, 10 } }
-- Whether a character with `skill` in a profession can raise it to `needs` at its level (recorded as it logs in: false
-- when it isn't known).
function ns.CanRaise(name, skill, needs)
  local entry = Characters()[name]
  for _, rank in ipairs(RANKS) do
    if needs > rank[1] then return skill > rank[1] or (entry and entry.level or 0) >= rank[2] end
  end
  return true
end

-- What all your characters can make together, for the What to do view. ns.PlanAll(fn, ...) calls fn(...) with materials
-- made by whichever of them can, one whose cooldown isn't over not (ns.planAll while it runs); outside it, only by this
-- character (ns.CanMake).
local makers = {} -- [spellID] = name, or false when nobody can; for one ns.PlanAll
local function Able(spellID, name)
  local known
  if name == myName then
    known = ns.IsKnown(spellID)
  elseif ns.planAll then
    local entry = ns.OtherCharacters()[name]
    local list = entry and entry.known and entry.known[ns.Recipes[spellID].p]
    known = list and list[spellID]
  end
  return known and ns.CooldownState(spellID, name) ~= "waiting" or false
end
local function Done(ok, ...)
  ns.planAll, makers = nil, {}
  if not ok then error((...), 0) end
  return ...
end
function ns.PlanAll(fn, ...)
  ns.planAll, makers = true, {}
  if ns.InWork() then return Done(true, fn(...)) end -- (no pcall: Work.lua, which clears it after an error)
  return Done(pcall(fn, ...))
end
-- Who makes a recipe now: `prefer` when they can, else this character, else (in ns.PlanAll) the one with the highest
-- skill in it; nil when nobody can.
function ns.MakerOf(spellID, prefer)
  if prefer and Able(spellID, prefer) then return prefer end
  if Able(spellID, myName) then return myName end
  if not ns.planAll then return nil end
  if makers[spellID] == nil then
    local best, skill = false, nil
    for name, entry in pairs(ns.OtherCharacters()) do
      local level = entry.skills and entry.skills[ns.Recipes[spellID].p] or 0
      if Able(spellID, name) and (not skill or level > skill or level == skill and name < best) then
        best, skill = name, level
      end
    end
    makers[spellID] = best
  end
  return makers[spellID] or nil
end
function ns.CanMake(spellID)
  if ns.planAll then return ns.MakerOf(spellID) ~= nil end
  return ns.IsKnown(spellID)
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
end

-- This character's specializations, for the others to know. Seen in game: Gnomish Engineer (20219).
local function ScanSpecialties()
  if not (Me() and IsPlayerSpell) then return end
  Me().special = {}
  for special in pairs(SPECIALTIES) do Me().special[special] = IsPlayerSpell(special) or nil end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("SKILL_LINES_CHANGED")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:RegisterEvent("PLAYER_LEVEL_UP")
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
    TiboCraftProfitCharDB.cooldowns = TiboCraftProfitCharDB.cooldowns or {}
    for spellID, live in pairs(TiboCraftProfitDB.liveRecipes or {}) do
      if ns.Recipes[spellID] then UseLive(spellID, live) end
    end
    -- Gear gains an older version's Upgrades view kept in each character's entry, read no more: they can be large.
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
    me.cooldowns = TiboCraftProfitCharDB.cooldowns
    me.level = UnitLevel("player")
    ScanSpecialties()
    ScanSkills()
    ScanItems()
  elseif event == "PLAYER_LEVEL_UP" then
    if Me() then Me().level = arg1 end
  elseif event == "PLAYER_LOGOUT" then
    ScanItems() -- the bags as you leave, for your other characters
  elseif event == "BANKFRAME_OPENED" or event == "BANKFRAME_CLOSED" then -- closing: after what you moved
    ScanItems(true)
  elseif event == "SKILL_LINES_CHANGED" then
    ScanSkills()
    ScanSpecialties()
  elseif event == "CRAFT_SHOW" or event == "CRAFT_UPDATE" then
    ScanCraft()
  else
    ScanTradeSkill()
  end
end)
