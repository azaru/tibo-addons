-- TiboHub: Masque as the provider of Skins (Skins.lua). From its wiki
-- (github.com/SFX-WoW/Masque/wiki): LibStub("Masque", true),
-- Masque:Group(addon, group) and Group:AddButton(button, regions, type,
-- strict); "Aura" is its type for a plain icon, and `strict` keeps it to the
-- regions passed.
-- TODO: the wiki does not say whether a plain Frame (not a Button) is
-- accepted. Not tested in game.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local M = { key = "Masque", name = "Masque" }

function M.Api()
    return LibStub and LibStub("Masque", true) or nil
end

local groups = {} -- owner .. "\n" .. group -> Masque's group, asked once

function M.AddButton(owner, group, button, regions)
    local id = owner .. "\n" .. group
    if groups[id] == nil then
        groups[id] = M.Api():Group(owner, group) or false
    end
    if not groups[id] then
        return false
    end
    groups[id]:AddButton(button, regions, "Aura", true)
    return true
end

Hub.Registry.Add("skins", M)
