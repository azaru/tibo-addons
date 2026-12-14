-- Settings a character can take as its own. Three groups of the account's
-- settings (TiboRoleBindDB) can each be switched, per character, to a copy
-- of their own; every other setting is the account's alone. The rest of the
-- addon reads and writes a grouped setting through ns.opt, which sends it to
-- the copy or to the account, and reads the account-only ones from
-- TiboRoleBindDB directly. Not tested in game.
--
-- TiboRoleBindCharDB.ownSettings (group: "behaviour", "overlay" or "addon"):
--   on       group -> true: this character uses its own copy of that group
--   copies   group -> { key = value }: the copy, kept when the group goes
--            back to the account and used again if it is switched once more
-- License: GPL-3.0-or-later.
local _, ns = ...

-- The groups and their TiboRoleBindDB keys.
local GROUPS = {
    behaviour = { "mouseover", "noChain", "keepEmptyKeys", "keysFollowHUD", "npcFirst" },
    overlay = { "hudMovement", "hudMouseFirst", "hudCombatOnly", "hudColors", "hudMods", "hudScale", "hudAlpha",
        "hudGap", "hudLabelSize", "hudGlowOffset", "hudHideEmpty", "hudHideTitle", "hudHideLabels",
        "hudHideNumbers", "hudNoFlash", "hudNoRange", "hudHideMods", "hintStyle" },
    addon = { "chat", "hideNext", "noHekili", "minimap" },
}
ns.SETTINGS_GROUPS = { "behaviour", "overlay", "addon" }

local GROUP_OF = {} -- key -> its group
for group, keys in pairs(GROUPS) do
    for _, key in ipairs(keys) do
        GROUP_OF[key] = group
    end
end

-- The table that holds `key` for this character right now: its copy when
-- the key's group is its own, else the account's (nil before ADDON_LOADED).
-- The saved variables are looked up on every call: they are made after
-- this file loads.
local function Holder(key)
    local group = GROUP_OF[key]
    local own = group and TiboRoleBindCharDB and TiboRoleBindCharDB.ownSettings
    if own and own.on and own.on[group] and own.copies and own.copies[group] then
        return own.copies[group]
    end
    return TiboRoleBindDB
end

-- ns.opt.<key> reads and writes a setting where this character keeps it.
-- In the character's copy a nil stays nil: it does not fall back to the
-- account's value.
ns.opt = setmetatable({}, {
    __index = function(_, key)
        local holder = Holder(key)
        if holder then
            return holder[key]
        end
    end,
    __newindex = function(_, key, value)
        Holder(key)[key] = value
    end,
})

local function DeepCopy(value)
    if type(value) ~= "table" then
        return value
    end
    local copy = {}
    for key, inner in pairs(value) do
        copy[key] = DeepCopy(inner)
    end
    return copy
end

-- Gives TiboRoleBindCharDB.ownSettings its shape, as an older or broken file
-- may have left it. Called at ADDON_LOADED, after the account's defaults.
function ns.InitSettingsScope()
    local own = TiboRoleBindCharDB.ownSettings or {}
    TiboRoleBindCharDB.ownSettings = own
    own.on = type(own.on) == "table" and own.on or {}
    own.copies = type(own.copies) == "table" and own.copies or {}
    for group in pairs(own.on) do
        if not GROUPS[group] or type(own.copies[group]) ~= "table" then
            own.on[group] = nil
        end
    end
    local addon = own.copies.addon
    if addon and type(addon.minimap) ~= "table" then
        addon.minimap = { shown = true, angle = 200 }
    end
end

-- True when this character uses its own copy of `group` (an entry of
-- ns.SETTINGS_GROUPS).
function ns.SettingsScope(group)
    local own = TiboRoleBindCharDB and TiboRoleBindCharDB.ownSettings
    return own and own.on and own.on[group] and true or false
end

-- Everything that shows or applies a grouped setting reads it again.
local function RefreshAll()
    ns.RequestApply()
    if ns.RefreshHUDSettings then
        ns.RefreshHUDSettings()
    end
    if ns.SyncHelper then
        ns.SyncHelper()
    end
    ns.UpdateMinimapButton()
    if ns.RefreshUI then
        ns.RefreshUI()
    end
end

-- Switches `group` to this character's own copy (`own` true) or back to the
-- account's settings. The first switch to its own copies the account's
-- values, so nothing changes at that moment; going back keeps the copy for
-- the next time.
function ns.SetSettingsScope(group, own)
    local data = TiboRoleBindCharDB.ownSettings
    own = own and true or nil
    if not GROUPS[group] or data.on[group] == own then
        return
    end
    if own and not data.copies[group] then
        local copy = {}
        for _, key in ipairs(GROUPS[group]) do
            copy[key] = DeepCopy(TiboRoleBindDB[key])
        end
        data.copies[group] = copy
    end
    data.on[group] = own
    RefreshAll()
end
