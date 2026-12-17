-- The fast loot module: with the game's auto loot on, everything in the loot
-- window is taken as soon as the game has it ready (LOOT_READY), not slot by
-- slot as the window draws. Once per loot window: LOOT_READY may come more
-- than once for the same one, so it is taken again only after LOOT_CLOSED.
-- The game's auto loot key (Shift at first) switches it as it switches auto
-- loot. What the game asks about a looted item (bind on pickup, a full bag)
-- is left to the game.
--
-- Settings, in TiboQoLDB.modules.fastLoot (Core.lua):
--   enabled = whether the module is on (default true)
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

local module = { key = "fastLoot", defaults = { enabled = true } }
module.title = L["Fast loot"]
module.summary = L["Loot taken at once"]
module.description = L["With the game's auto loot on, takes everything as the loot window opens, without waiting "
    .. "for it to draw each item. The auto loot key (Shift at first) switches it as it does auto loot. Turn off "
    .. "any other addon that does the same."]

local events
local taken -- whether this loot window was taken already

-- Whether the game would auto loot now: its setting, switched by its key.
-- GetCVarBool, IsModifiedClick, GetNumLootItems and LootSlot are called
-- unguarded on this client by Faster Loot (FasterLoot.lua), whose .toc
-- declares 16001. Not tested in game.
local function AutoLoot()
    local get = C_CVar and C_CVar.GetCVarBool or GetCVarBool
    if not get then
        return false
    end
    local okSetting, setting = pcall(get, "autoLootDefault")
    local okKey, key = true, false
    if IsModifiedClick then
        okKey, key = pcall(IsModifiedClick, "AUTOLOOTTOGGLE")
    end
    return okSetting and okKey and (setting and true or false) ~= (key and true or false)
end

-- Every slot, the last first, as the game's own list shrinks from the end.
local function TakeAll()
    if not (GetNumLootItems and LootSlot) then
        return
    end
    local ok, count = pcall(GetNumLootItems)
    for slot = ok and tonumber(count) or 0, 1, -1 do
        pcall(LootSlot, slot)
    end
end

local function OnEvent(_, event)
    if event == "LOOT_CLOSED" then
        taken = false
    elseif not taken then
        taken = true
        if AutoLoot() then
            TakeAll()
        end
    end
end

function module.Enable()
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
    end
    taken = false
    -- Both registered on this client by Faster Loot (FasterLoot.lua).
    events:RegisterEvent("LOOT_READY")
    events:RegisterEvent("LOOT_CLOSED")
end

function module.Disable()
    if events then
        events:UnregisterEvent("LOOT_READY")
        events:UnregisterEvent("LOOT_CLOSED")
    end
end

ns.AddModule(module)
