-- TiboKit's own texts in the game's language: ns.L, on the addon's private
-- table, which the kit's files read as `local L = select(2, ...).L`; a key
-- with no translation answers itself. The English sentence is its own key,
-- what varies goes in %s and %d, the same ones in the same order in every
-- language. Spanish for the esES and esMX clients. What an addon gives a
-- widget or a /tibo command of its own is that addon's text, not the kit's.
-- Left in English: slash commands and what is typed after them (the themes'
-- "dark" and "classic"), what /tibo check names as failed (widget types and
-- errors, for a bug report), and its window's title, which is never shown.
-- Well Rested and Legacy keep their English names, as TiboCraftProfit's
-- Spanish has them ("rango de Well Rested", "Ventajas de Legacy"): what a
-- Spanish client calls them was not seen in game.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

local locale = GetLocale and GetLocale()
if locale == "esES" or locale == "esMX" then
    -- Commands.lua: /tibo alone, and an unknown command
    L["|cffffd100TiboKit|r commands:"] = "|cffffd100TiboKit|r, comandos:"
    L["TiboKit: no command \"%s\""] = "TiboKit: no hay ningún comando \"%s\""

    -- Window.lua: /tibo scale, /tibo theme and the dialog after a theme change
    L["how big every Tibo window is drawn, in percent; a window shrinks further when the screen has no room for it"] = "el tamaño con que se dibuja cada ventana Tibo, en porcentaje; una ventana se encoge más cuando no cabe en la pantalla"
    L["TiboKit: /tibo scale <70-150> sets how big every Tibo window is drawn, in percent"] = "TiboKit: /tibo scale <70-150> fija el tamaño con que se dibuja cada ventana Tibo, en porcentaje"
    L["TiboKit: Tibo windows are drawn at %d%%"] = "TiboKit: las ventanas Tibo se dibujan al %d%%"
    L["how every Tibo window is drawn: dark, or classic as the game's own windows"] = "cómo se dibuja cada ventana Tibo: dark, oscuro, o classic, como las ventanas del propio juego"
    L["TiboKit: /tibo theme dark or /tibo theme classic sets how every Tibo window is drawn"] = "TiboKit: /tibo theme dark o /tibo theme classic fija cómo se dibuja cada ventana Tibo"
    L["TiboKit: Tibo windows are drawn in the %s theme"] = "TiboKit: las ventanas Tibo se dibujan con el tema %s"
    L["dark"] = "oscuro"
    L["classic"] = "clásico"
    L["; a window opened before changes after /reload"] = "; una ventana abierta antes cambia tras /reload"
    L["Tibo windows show the new theme after the interface reloads."] = "Las ventanas Tibo muestran el tema nuevo al recargar la interfaz."
    L["Reload now"] = "Recargar ahora"
    L["Later"] = "Más tarde"

    -- Widgets.lua: the look card, at the end of every addon's settings
    L["Look"] = "Aspecto"
    L["Window size, %"] = "Tamaño de ventana, %"
    L["How big every Tibo window is drawn, from 70 to 150; smaller when the screen has no room for it. On all your characters. Also /tibo scale."] = "El tamaño con que se dibuja cada ventana Tibo, de 70 a 150; menor cuando no cabe en la pantalla. En todos tus personajes. También /tibo scale."
    L["Theme"] = "Tema"
    L["How every Tibo window is drawn: dark, or classic as the game's own windows. Changing it offers to reload the interface. On all your characters. Also /tibo theme."] = "Cómo se dibuja cada ventana Tibo: oscuro, o clásico como las ventanas del propio juego. Al cambiarlo se ofrece recargar la interfaz. En todos tus personajes. También /tibo theme."

    -- Minimap.lua: the last line of a minimap button's tip
    L["Drag: move"] = "Arrastrar: mover"

    -- Rested.lua: the rested XP window and /tibo rested
    L["With Well Rested rank %d (set with /tibo rested <0-5>)"] = "Con el rango %d de Well Rested (se fija con /tibo rested <0-5>)"
    L["no data yet: log in on it once"] = "aún sin datos: conéctate con él una vez"
    L["top level, no rested XP"] = "nivel máximo, sin XP de descanso"
    L["resting"] = "descansando"
    L["not resting"] = "sin descansar"
    L["logged out resting"] = "desconectado descansando"
    L["logged out away from an inn"] = "desconectado fuera de una posada"
    L["level %d"] = "nivel %d"
    L["(%.1f levels, %d / %d)"] = "(%.1f niveles, %d / %d)"
    L["full"] = "llena"
    L["full in %s %s"] = "llena en %s %s"
    L["%.1f days"] = "%.1f días"
    L[" (%.1f in an inn)"] = " (%.1f en una posada)"
    L["Rested XP"] = "XP de descanso"
    L["every character's rested XP and when it's full; a number sets your Well Rested rank (Legacy)"] = "la XP de descanso de cada personaje y cuándo está llena; un número fija tu rango de Well Rested (Legacy)"
    L["TiboKit: /tibo rested <0-5> sets your Well Rested rank (the Legacy perk) for every character"] = "TiboKit: /tibo rested <0-5> fija tu rango de Well Rested (la ventaja de Legacy) para todos tus personajes"

    -- Check.lua: /tibo check
    L["TiboKit: /tibo check recorded %d widget methods from %d of %d widgets; failed: %s"] = "TiboKit: /tibo check ha registrado %d métodos de widget de %d de %d widgets; fallidos: %s"
    L["none"] = "ninguno"
    L["TiboKit: /reload writes it to disk, where tools/check.sh reads it."] = "TiboKit: /reload lo escribe en el disco, donde lo lee tools/check.sh."
    L["records the game's widget methods and how it places a window, for the offline checks; /reload to save"] = "registra los métodos de widget del juego y cómo coloca una ventana, para las comprobaciones fuera del juego; /reload para guardarlo"
end
