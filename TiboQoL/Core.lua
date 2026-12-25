-- TiboQoL's core: the list of modules, their saved settings, turning each on
-- and off, and the minimap button. Each module is a file of its own that adds
-- itself with ns.AddModule, listed in the .toc after this file and before
-- UI.lua; the settings window (UI.lua) builds a row of its list and a page
-- for each from the list.
-- A module is a table:
--   key          its name in the saved settings ("flightBar"; never
--                "general", the window's entry for what is no module)
--   title        its name in the window's list and on its page, in the
--                player's language
--   summary      optional: one short line under its title in the list, in
--                the player's language (without it, the description, cut
--                to the line)
--   description  what it does, on its page and in its row's tip, in the
--                player's language
--   defaults     its settings and their defaults; `enabled` is the switch
--   Enable(settings)  turns it on (events, hooks, frames); `settings` is its
--                table in TiboQoLDB.modules, defaults filled in
--   Disable()    turns it off fully: events unregistered, hooks inert,
--                frames hidden
--   Rows(settings)    optional: its own rows on its page, under its
--                switch, as Kit.SettingsCard's; built once, with the window
--   WindowHidden()    optional: runs when the settings window closes
--   command      optional: a word for /tibo qol <word> ("items"), which
--                runs Command() while the module is on (UI.lua)
-- A module whose rows change outside a click on them redraws the window with
-- ns.Redraw (UI.lua; nil before it loads).
--
-- Account-wide, in TiboQoLDB:
--   modules[key] = a module's settings: `enabled`, and its own keys (listed
--     in its file)
--   minimap = { shown, angle }: the minimap button (Kit.MinimapButton's
--     state): whether it shows, and where on the minimap's edge (nil: the
--     kit's place)
--   selected = the entry the settings window shows: "general" or a module's
--     key (nil, or a module no longer there: "general")
-- Per character, in TiboQoLCharDB: each module's own keys, listed in its
-- file (FlightBar.lua: `flight`; Disenchant.lua: `disenchant`; XPGold.lua:
-- `xpGold`; QuestItems.lua: `questItemsKeep`; QuestTypes.lua:
-- `questTypesKeep`).
-- License: GPL-3.0-or-later.
local addonName, ns = ...
local Kit, L = TiboKit, ns.L

-- A gear: this path is used by other addons installed on Forever
-- (OpenMap/API.lua:187; Questie's Journey window by its file ID, 134063).
ns.ICON = "Interface\\Icons\\INV_Misc_Gear_01"

ns.modules = {}

-- Adds `module` (see above) to the list, in the order the files load.
function ns.AddModule(module)
    ns.modules[#ns.modules + 1] = module
end

-- TiboQoLDB, with what is missing defaulted; nil before the game has read it.
local function Store()
    if not ns.loaded then
        return nil
    end
    if type(TiboQoLDB) ~= "table" then
        TiboQoLDB = {}
    end
    if type(TiboQoLDB.modules) ~= "table" then
        TiboQoLDB.modules = {}
    end
    if type(TiboQoLDB.minimap) ~= "table" then
        TiboQoLDB.minimap = { shown = true }
    end
    return TiboQoLDB
end
ns.Store = Store

-- The settings of module `key`, its defaults filled in where missing.
function ns.Settings(key)
    local store = Store()
    if not store then
        return nil
    end
    local settings = store.modules[key]
    if type(settings) ~= "table" then
        settings = {}
        store.modules[key] = settings
    end
    for _, module in ipairs(ns.modules) do
        if module.key == key then
            for name, value in pairs(module.defaults or {}) do
                if settings[name] == nil then
                    settings[name] = value
                end
            end
        end
    end
    return settings
end

-- This character's saved table (TiboQoLCharDB), made when missing.
function ns.Character()
    if type(TiboQoLCharDB) ~= "table" then
        TiboQoLCharDB = {}
    end
    return TiboQoLCharDB
end

-- Runs `fn(argument)`, a module's, reporting an error without stopping the
-- rest. (Lua 5.1's xpcall passes no arguments on: hence the closure.)
local function Run(fn, argument)
    if fn then
        xpcall(function() return fn(argument) end, geterrorhandler())
    end
end

-- The first of `features` (TiboHub.Has's) that `hub` (TiboHub, there) can't
-- give, as why and which: "unknown" for one it doesn't have (it is too old),
-- "error" when it can't be asked, or its own reason (no addon for it). Nil
-- when it gives them all.
function ns.HubLacks(hub, features)
    if type(hub.Has) ~= "function" then
        return "unknown", features[1]
    end
    for _, feature in ipairs(features) do
        local ok, there, why = pcall(hub.Has, feature)
        if not (ok and there) then
            return ok and why or "error", feature
        end
    end
    return nil
end

-- The name of the addon that gives `hub` its `feature`, or would, to tell the
-- player what to install; nil when it knows none.
function ns.HubName(hub, feature)
    local ok, source = pcall(hub.Source, feature)
    return ok and type(source) == "table" and source.name or nil
end

-- Turns `module` on or off and saves it.
function ns.SetEnabled(module, on)
    local settings = ns.Settings(module.key)
    if not settings then
        return
    end
    settings.enabled = on and true or false
    if on then
        Run(module.Enable, settings)
    else
        Run(module.Disable)
    end
end

-- Minimap button -------------------------------------------------------------

local button

-- TiboQoLDB.minimap, the button's state (see above).
function ns.MinimapState()
    return Store().minimap
end

-- Shows or hides the minimap button as TiboQoLDB.minimap.shown says; made
-- the first time it is to show.
function ns.UpdateMinimapButton()
    local store = Store()
    if not (store and Minimap) then
        return
    end
    if store.minimap.shown and not button then
        -- The tip every Tibo button shows; the kit adds its line for dragging.
        button = Kit.MinimapButton("TiboQoLMinimapButton", ns.ICON, store.minimap, function()
            ns.ToggleWindow()
        end, { "TiboQoL", L["Click: settings"] })
    end
    if button then
        button:Refresh()
    end
end

-- Loading ----------------------------------------------------------------------

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name ~= addonName then
        return
    end
    self:UnregisterEvent("ADDON_LOADED")
    ns.loaded = true
    for _, module in ipairs(ns.modules) do
        if ns.Settings(module.key).enabled then
            Run(module.Enable, ns.Settings(module.key))
        end
    end
    Run(ns.UpdateMinimapButton)
end)
