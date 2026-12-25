-- The consumable cooldowns module: a line in the tooltip of an item whose
-- use puts others on cooldown too (a potion: every potion, 2 minutes), with
-- how long and which. The player reports that the game's own tooltip does
-- not say it, and no game call known gives it, so it is read from
-- CooldownData.lua. An item's own cooldown (Thistle Tea's 5 minutes) is left
-- to the game. Which cooldowns the game's tooltip does show: not tested in
-- game.
--
-- Settings, in TiboQoLDB.modules.cooldowns (Core.lua):
--   enabled = whether the module is on (default true)
-- License: GPL-3.0-or-later.
local _, ns = ...
local Kit, L = TiboKit, ns.L
local C_MUTED = Kit.C_MUTED

local module = { key = "cooldowns", defaults = { enabled = true } }
module.title = L["Consumable cooldowns"]
module.summary = L["The one they share"]
module.description = L["Adds to the tooltip of potions, healthstones, bombs and other consumables the cooldown they "
    .. "share, which the game leaves out: how long it is and what else it stops you using."]

-- The groups of CooldownData.lua, as the line names them.
local GROUPS = {
    potions = L["potions"],
    bombs = L["bombs and other devices"],
    stones = L["healthstones, mana gems, runes"],
    soulstones = L["soulstones"],
    camp = L["camp objects"],
    campfire = L["campfire kits"],
    blastedLands = L["Blasted Lands consumables"],
}

local lines -- item ID -> its line, made the first time the module is on
local on = false

local function Length(seconds)
    if seconds >= 3600 then
        return L["%d h"]:format(seconds / 3600)
    elseif seconds >= 60 then
        return L["%d min"]:format(seconds / 60)
    end
    return L["%d s"]:format(seconds)
end

local function MakeLines()
    lines = {}
    for group, lengths in pairs(ns.SharedCooldowns) do
        for seconds, items in pairs(lengths) do
            local line = L["Shared cooldown: %s (%s)"]:format(Length(seconds), GROUPS[group])
            for _, item in ipairs(items) do
                lines[item] = line
            end
        end
    end
end

local function OnItemTooltip(tooltip, data)
    local line = on and data and data.id and lines[data.id]
    if line then
        tooltip:AddLine(line, C_MUTED[1], C_MUTED[2], C_MUTED[3])
    end
end

function module.Enable()
    on = true
    -- A post-call cannot be taken back, so it is registered once and adds
    -- nothing while the module is off. TiboCraftProfit's item lines, added the
    -- same way, were seen in game (its Tooltip.lua).
    if not lines and TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum
        and Enum.TooltipDataType then
        MakeLines()
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItemTooltip)
    end
end

function module.Disable()
    on = false
end

ns.AddModule(module)
