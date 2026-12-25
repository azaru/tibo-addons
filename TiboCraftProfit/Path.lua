local addonName, ns = ...

-- /tcp path: level Enchanting and a crafting profession together. TiboCraftProfit plans no route of its own: it takes
-- SkillUp Forever's two routes (public API, Professions, minor 6: each route's crafts with their counts and skill
-- ranges, priced live by SkillUp) and crosses them. The crafter's items are disenchanted once Enchanting is high
-- enough, and what they give goes into Enchanting's crafts before anything is bought. SkillUp is read through
-- TiboHub.Crafting; an open window is drawn again when SkillUp says its answers changed (ns.PathChanged).
-- License: GPL-3.0-or-later.
local Crafting = TiboHub.Crafting
local L = ns.L

-- Expected materials from disenchanting one item, { [itemID] = count }, or nil if it doesn't disenchant.
local function Yield(itemID)
  local _, outcomes = ns.DisenchantValue(itemID)
  if not outcomes then return nil end
  local yield = {}
  for _, o in ipairs(outcomes) do yield[o.itemID] = (yield[o.itemID] or 0) + o.chance / 100 * (o.min + o.max) / 2 end
  return yield
end

-- Whether to disenchant a craft's items at this Enchanting skill: it disenchants, the skill is enough, and a vendor
-- doesn't pay more than its materials are worth (unknown when a material has no price: disenchant then too).
local function Disenchants(step, skill)
  local need = step.itemID and ns.DisenchantSkill(step.itemID)
  if not (need and skill >= need) then return nil end
  local value = ns.DisenchantValue(step.itemID)
  if value and ns.SellValue(step.itemID) >= value then return nil end
  return Yield(step.itemID)
end

local function Materials(step) -- an Enchanting step's materials, { itemID, count, ... }
  local recipe = ns.Recipes[step.spellID]
  local list = {}
  for i = 1, recipe and #recipe.r or 0, 2 do table.insert(list, { recipe.r[i], recipe.r[i + 1] * step.count }) end
  return list
end

local function Count(n) return math.floor(n + 0.5) end

-- A route step's recipe name: SkillUp's, else TiboCraftProfit's (SkillUp's is nil until the game has the spell's name).
local function Name(spellID, name)
  return name or ns.Recipes[spellID] and ns.Recipes[spellID].n or string.format(L["recipe %s"], tostring(spellID))
end

-- The materials SkillUp's route makes for a step (API.SubComponents, minor 4), deepest first, as "30 Bolt of Silk
-- Cloth", leaving out recipes that are steps of the routes themselves; "" when none.
local function MadeFirst(step, inRoute)
  if not TiboHub.Has("crafting.SubComponents") then return "" end
  local ok, subs = pcall(Crafting.SubComponents, step.spellID, step.count)
  local parts = {}
  for _, sub in ipairs(ok and type(subs) == "table" and subs or {}) do
    if not inRoute[sub.recipeID] then table.insert(parts, sub.crafts .. " " .. Name(sub.recipeID)) end
  end
  return table.concat(parts, ", ")
end

-- "12 Strange Dust, 3 Lesser Magic Essence" for { [itemID] = count }, by name, leaving out what rounds to none.
local function List(counts)
  local ids = {}
  for itemID, n in pairs(counts) do if Count(n) > 0 then table.insert(ids, itemID) end end
  table.sort(ids, function(a, b) return ns.ItemName(a) < ns.ItemName(b) end)
  for k, itemID in ipairs(ids) do ids[k] = Count(counts[itemID]) .. " " .. ns.ItemName(itemID) end
  return table.concat(ids, ", ")
end

local ROUTE_RECIPES = 25 -- the most recipes of a route SkillUp's API gives

-- The routes crossed into steps, in order: { profession, from, to, what ("15x Brown Linen Robe"), train (learn it
-- first), details (lines under it: what to make first, what disenchanting gives, what Enchanting uses) }; then
-- the notes for after the list, and where each route ends. `craftName`: the crafting profession's name in the data.
local function Cross(ench, craft, craftName)
  local E, C = ench.recipes, craft.recipes
  local eSkill, eEnd = ench.rank, #E > 0 and E[#E].toRank or ench.rank
  local cStart, cEnd = craft.rank, #C > 0 and C[#C].toRank or craft.rank
  local stock, steps, notes, inRoute = {}, {}, {}, {}
  for _, step in ipairs(E) do inRoute[step.spellID] = true end
  for _, step in ipairs(C) do inRoute[step.spellID] = true end
  local i, j = 1, 1
  local function Progress(step, start, finish) return finish > start and (step.fromRank - start) / (finish - start) or 1 end
  while i <= #E or j <= #C do
    local e, c = E[i], C[j]
    local craftFirst
    if not e or not c then
      craftFirst = c ~= nil
    else
      local need = c.itemID and ns.DisenchantSkill(c.itemID)
      local yield = Disenchants(c, eSkill)
      local short = false -- does the craft give something the next Enchanting step still has to buy?
      for _, m in ipairs(yield and Materials(e) or {}) do
        if yield[m[1]] and (stock[m[1]] or 0) < m[2] then short = true end
      end
      if need and eSkill < need and eEnd >= need and Yield(c.itemID) then
        craftFirst = false -- Enchanting first, so these can be disenchanted
      elseif short then
        craftFirst = true
      else
        craftFirst = Progress(c, cStart, cEnd) <= Progress(e, ench.rank, eEnd)
      end
    end
    local step = craftFirst and c or e
    local made = MadeFirst(step, inRoute)
    local row = { profession = craftFirst and craftName or "Enchanting", from = step.fromRank, to = step.toRank,
      what = step.count .. "x " .. Name(step.spellID, step.name), train = step.learned == false, details = {} }
    if made ~= "" then table.insert(row.details, string.format(L["first craft %s"], made)) end
    if craftFirst then
      local yield = Disenchants(c, eSkill)
      if yield then
        local gives = {}
        for itemID, n in pairs(yield) do
          gives[itemID] = n * c.count
          stock[itemID] = (stock[itemID] or 0) + n * c.count
        end
        table.insert(row.details, string.format(L["disenchant them: ~%s"], List(gives)))
      end
      j = j + 1
    else
      local parts = {}
      for _, m in ipairs(Materials(e)) do
        local itemID, need = m[1], m[2]
        local own = math.min(stock[itemID] or 0, need)
        stock[itemID] = (stock[itemID] or 0) - own
        if Count(own) > 0 then
          table.insert(parts, string.format(L["%d %s (%d from your disenchants)"], need, ns.ItemName(itemID),
            Count(own)))
        else
          table.insert(parts, need .. " " .. ns.ItemName(itemID))
        end
      end
      if #parts > 0 then table.insert(row.details, string.format(L["uses %s"], table.concat(parts, ", "))) end
      eSkill = e.toRank
      i = i + 1
    end
    table.insert(steps, row)
  end
  local left = List(stock)
  if left ~= "" then table.insert(notes, string.format(L["Left over from disenchanting: ~%s (sell or keep)"], left)) end
  if #E >= ROUTE_RECIPES or #C >= ROUTE_RECIPES then
    table.insert(notes, string.format(L["%s gives the first %d recipes of a route: type /tcp path again once " ..
      "you're past these."], ns.ProviderName("crafting"), ROUTE_RECIPES))
  end
  return steps, notes, cEnd, eEnd
end

-- The path, { title, steps, notes } (see Cross), or nil and why not.
function ns.Path()
  if not (ns.Uses("crafting") and TiboHub.Has("crafting.Professions")) then
    return nil, string.format(L["TiboCraftProfit: /tcp path needs %s, which plans each profession's route."],
      ns.ProviderName("crafting"))
  end
  ns.FollowCrafting()
  local ok, list, reason = pcall(Crafting.Professions, { recipes = ROUTE_RECIPES })
  if not ok or type(list) ~= "table" then
    return nil, string.format(reason == "loading"
      and L["TiboCraftProfit: %s is still loading, try again in a moment."]
      or L["TiboCraftProfit: %s didn't give its routes."], ns.ProviderName("crafting"))
  end
  -- By skill line: SkillUp names a profession in the client's language.
  local ench, craft, craftName
  for _, entry in ipairs(list) do
    local name = ns.ProfessionLines[entry.skillLineID]
    if name == "Enchanting" then
      ench = entry
    elseif not craft and name and ns.ProfessionNames[name] and not ns.SecondaryProfessions[name] then
      craft, craftName = entry, name
    end
  end
  if not (ench and craft) then
    return nil, L["TiboCraftProfit: /tcp path is for a character with Enchanting and a profession that crafts gear."]
  end
  local steps, notes, cEnd, eEnd = Cross(ench, craft, craftName)
  return { title = string.format(L["%s %d to %d, Enchanting %d to %d"], ns.ProfessionText(craftName), craft.rank,
    cEnd, ench.rank, eEnd),
    steps = steps, notes = notes }
end

-- The path's window: one row per step, the profession, its skill range and what to craft, with the details under
-- it in grey. Draw fills it with `path` (ns.Path's), at the window's width; resized with the kit's grip, it draws the
-- last path again. Its base width is the least: the help under the title has room for three lines there.
local COLORS = { Enchanting = "|cffb48cff" }
local WIDTH = 620
local window, shown
local function Draw(path)
  shown = path
  if not window then
    -- A short title: the route, which a title would lose past the X, starts the help under it (room for three lines).
    local f = ns.Window("TiboCraftProfitPathWindow", WIDTH, 460 + ns.BAND_HEIGHT - 10, L["Profession path"], "DIALOG",
      nil, nil, { minWidth = WIDTH, minHeight = 300, maxWidth = 4000, maxHeight = 4000,
        onResize = function() if shown then Draw(shown) end end })
    f.help = TiboKit.Text(f, "GameFontNormalSmall", TiboKit.C_MUTED)
    f.help:SetPoint("TOPLEFT", 14, -(ns.BAND_HEIGHT + 6))
    f.help:SetPoint("TOPRIGHT", -14, -(ns.BAND_HEIGHT + 6))
    f.help:SetJustifyH("LEFT")
    f.scroll = TiboKit.Scroll(f, 60)
    f.scroll:SetPoint("TOPLEFT", 14, -(ns.BAND_HEIGHT + 52))
    f.scroll:SetPoint("BOTTOMRIGHT", -24, 22) -- (its bar above the grip's corner)
    f.content = f.scroll.content
    f.rows = {}
    window = f
  end
  local content, y = window.content, 0
  local width = window:GetWidth() - 60 -- the scroll's, less its bar's room
  content:SetWidth(width)
  local function Row(k)
    local row = window.rows[k]
    if not row then
      row = {}
      for _, key in ipairs({ "profession", "range", "text" }) do
        row[key] = TiboKit.Text(content, "GameFontHighlight")
        row[key]:SetJustifyH("LEFT")
        row[key]:SetJustifyV("TOP")
      end
      row.range:SetWidth(60)
      window.rows[k] = row
    end
    for _, key in ipairs({ "profession", "range", "text" }) do
      row[key]:ClearAllPoints()
      row[key]:Show()
    end
    return row
  end
  local k = 0
  for _, step in ipairs(path.steps) do
    k = k + 1
    local row = Row(k)
    row.profession:SetPoint("TOPLEFT", 0, -y)
    row.range:SetPoint("TOPLEFT", 100, -y)
    row.text:SetPoint("TOPLEFT", 160, -y)
    row.text:SetWidth(width - 160)
    row.profession:SetText((COLORS[step.profession] or TiboKit.Hex(TiboKit.C_GOLD))
      .. ns.ProfessionText(step.profession) .. "|r")
    row.range:SetText(step.from .. "-" .. step.to)
    local text = step.what
      .. (step.train and "  " .. TiboKit.Hex(TiboKit.C_EMPTY) .. L["(train it first)"] .. "|r" or "")
    if #step.details > 0 then
      text = text .. "\n" .. TiboKit.Hex(TiboKit.C_MUTED) .. table.concat(step.details, "\n") .. "|r"
    end
    row.text:SetText(text)
    y = y + math.max(row.text:GetStringHeight(), row.profession:GetStringHeight()) + 8
  end
  for _, note in ipairs(path.notes) do
    k = k + 1
    local row = Row(k)
    row.profession:SetText("")
    row.range:SetText("")
    row.text:SetPoint("TOPLEFT", 0, -y)
    row.text:SetWidth(width)
    row.text:SetText(TiboKit.Hex(TiboKit.C_GOLD) .. note .. "|r")
    y = y + row.text:GetStringHeight() + 8
  end
  for extra = k + 1, #window.rows do
    for _, key in ipairs({ "profession", "range", "text" }) do window.rows[extra][key]:Hide() end
  end
  window.scroll:Fit(y)
  local crafting = ns.ProviderName("crafting")
  window.help:SetText(string.format(L["%s. %s's routes to the targets on its route page, crossed by " ..
    "TiboCraftProfit with today's prices each time you type /tcp path or %s's routes change. Not counting " ..
    "what you hold."], path.title, crafting, crafting))
end

function ns.ShowPath()
  local path, why = ns.Path()
  if not path then print(why) return end
  Draw(path)
  window:Show()
end

-- SkillUp Forever's answers changed (ns.FollowCrafting): an open window is drawn again, and left as it was when
-- there is no path now (SkillUp loading again, say).
function ns.PathChanged()
  if not (window and window:IsShown()) then return end
  local path = ns.Path()
  if path then Draw(path) end
end
