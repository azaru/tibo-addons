-- Window texts: English by default, the language of the Tibo addons on top
-- of it (TiboKit.Language: the player's choice, else the client's).
-- Each language lives in Locales/<code>.lua and registers ns.LOCALES.<code>.
-- License: GPL-3.0-or-later.
local _, ns = ...

-- Missing keys fall back to the key itself, so plain English sentences are
-- their own keys. Role names and descriptions use "role.<id>" / "desc.<id>".
local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

local locale = TiboKit.Language()
if locale == "esMX" then
    locale = "esES" -- the Spanish table serves both
end
for key, text in pairs(ns.LOCALES.enUS) do
    L[key] = text
end
if locale ~= "enUS" and ns.LOCALES[locale] then
    for key, text in pairs(ns.LOCALES[locale]) do
        L[key] = text
    end
end
