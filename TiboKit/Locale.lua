-- TiboKit's own texts in the language the player chose: ns.L, on the addon's
-- private table, which the kit's files read as `local L = select(2, ...).L`;
-- a key with no translation answers itself. This file runs before the game
-- has read TiboKitDB, so it fills L for the client's language
-- (GetLocale()); ns.FillTexts(code) fills the same table again for another
-- language, which Window.lua does for Kit.Language() once TiboKitDB is read.
-- A text the kit shows is read from L when shown, never kept from when a file
-- loads. Nothing here but GetLocale: tools/locale_check.lua and
-- tools/theme_test.lua load this file alone. The English sentence is its own key,
-- what varies goes in %s and %d, the same ones in the same order in every
-- language. Spanish for the esES and esMX clients; French (frFR) and German
-- (deDE) too, since TiboRoleBind is played in them: with its words where it
-- has the same idea, and its "vous" and "du". What an addon gives a
-- widget or a /tibo command of its own is that addon's text, not the kit's.
-- Left in English: slash commands and what is typed after them (the themes'
-- "dark" and "classic"), what /tibo check names as failed (widget types and
-- errors, for a bug report), and its window's title, which is never shown.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

-- Empties L, then gives it the texts of language `locale`, a GetLocale()
-- code: English, or a language the kit has no texts in, leaves it empty.
function ns.FillTexts(locale)
    for key in pairs(L) do
        L[key] = nil
    end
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
        L["Tibo addons show the new language after the interface reloads."] = "Los addons Tibo muestran el idioma nuevo al recargar la interfaz."
        -- the grip of a resizable window
        L["Drag: resize"] = "Arrastrar: cambiar el tamaño"
        L["Double-click: default size"] = "Doble clic: tamaño predeterminado"

        -- Widgets.lua: the look card, at the end of every addon's settings
        L["Look"] = "Aspecto"
        L["Window size, %"] = "Tamaño de ventana, %"
        L["How big every Tibo window is drawn, from 70 to 150; smaller when the screen has no room for it. On all your characters. Also /tibo scale."] = "El tamaño con que se dibuja cada ventana Tibo, de 70 a 150; menor cuando no cabe en la pantalla. En todos tus personajes. También /tibo scale."
        L["Theme"] = "Tema"
        L["How every Tibo window is drawn: dark, or classic as the game's own windows. Changing it offers to reload the interface. On all your characters. Also /tibo theme."] = "Cómo se dibuja cada ventana Tibo: oscuro, o clásico como las ventanas del propio juego. Al cambiarlo se ofrece recargar la interfaz. En todos tus personajes. También /tibo theme."
        L["Language"] = "Idioma"
        L["The language every Tibo addon shows its texts in. Automatic: the game's. An addon with no texts in that language shows them in English. Changing it offers to reload the interface, after which it shows. On all your characters."] = "El idioma en que cada addon Tibo muestra sus textos. Automático: el del juego. Un addon sin textos en ese idioma los muestra en inglés. Al cambiarlo se ofrece recargar la interfaz, tras lo cual se muestra. En todos tus personajes."
        L["Automatic"] = "Automático"
        L["Tour"] = "Visita guiada"
        L["The cards that show what each part of this window is for, as the first time it opened."] = "Las tarjetas que enseñan para qué sirve cada parte de esta ventana, como la primera vez que se abrió."
        L["Show"] = "Ver"

        -- Tour.lua: a tour's cards
        L["Skip"] = "Omitir"
        L["Back"] = "Atrás"
        L["Next"] = "Siguiente"
        L["Done"] = "Hecho"
        L["%d of %d"] = "%d de %d"
        L["Try it: %s"] = "Pruébalo: %s"
        L["Well done!"] = "¡Muy bien!"

        -- Minimap.lua: the last line of a minimap button's tip
        L["Drag: move"] = "Arrastrar: mover"

        -- Check.lua: /tibo check
        L["TiboKit: /tibo check recorded %d widget methods from %d of %d widgets; failed: %s"] = "TiboKit: /tibo check ha registrado %d métodos de widget de %d de %d widgets; fallidos: %s"
        L["none"] = "ninguno"
        L["TiboKit: /reload writes it to disk, where tools/check.sh reads it."] = "TiboKit: /reload lo escribe en el disco, donde lo lee tools/check.sh."
        L["records the game's widget methods and how it places a window, for the offline checks; /reload to save"] = "registra los métodos de widget del juego y cómo coloca una ventana, para las comprobaciones fuera del juego; /reload para guardarlo"
    elseif locale == "frFR" then
        -- Commands.lua: /tibo alone, and an unknown command
        L["|cffffd100TiboKit|r commands:"] = "|cffffd100TiboKit|r, commandes :"
        L["TiboKit: no command \"%s\""] = "TiboKit : commande \"%s\" inconnue"

        -- Window.lua: /tibo scale, /tibo theme and the dialog after a theme change
        L["how big every Tibo window is drawn, in percent; a window shrinks further when the screen has no room for it"] = "la taille d'affichage de chaque fenêtre Tibo, en pourcentage ; une fenêtre rétrécit encore si elle ne tient pas à l'écran"
        L["TiboKit: /tibo scale <70-150> sets how big every Tibo window is drawn, in percent"] = "TiboKit : /tibo scale <70-150> fixe la taille d'affichage de chaque fenêtre Tibo, en pourcentage"
        L["TiboKit: Tibo windows are drawn at %d%%"] = "TiboKit : les fenêtres Tibo s'affichent à %d%%"
        L["how every Tibo window is drawn: dark, or classic as the game's own windows"] = "l'aspect de chaque fenêtre Tibo : dark, sombre, ou classic, comme les fenêtres du jeu"
        L["TiboKit: /tibo theme dark or /tibo theme classic sets how every Tibo window is drawn"] = "TiboKit : /tibo theme dark ou /tibo theme classic fixe l'aspect de chaque fenêtre Tibo"
        L["TiboKit: Tibo windows are drawn in the %s theme"] = "TiboKit : les fenêtres Tibo s'affichent avec le thème %s"
        L["dark"] = "sombre"
        L["classic"] = "classique"
        L["; a window opened before changes after /reload"] = " ; une fenêtre déjà ouverte change après /reload"
        L["Tibo windows show the new theme after the interface reloads."] = "Les fenêtres Tibo affichent le nouveau thème après le rechargement de l'interface."
        L["Reload now"] = "Recharger maintenant"
        L["Later"] = "Plus tard"
        L["Tibo addons show the new language after the interface reloads."] = "Les addons Tibo s'affichent dans la nouvelle langue après le rechargement de l'interface."
        -- the grip of a resizable window
        L["Drag: resize"] = "Glisser : redimensionner"
        L["Double-click: default size"] = "Double-clic : taille par défaut"

        -- Widgets.lua: the look card, at the end of every addon's settings
        L["Look"] = "Apparence"
        L["Window size, %"] = "Taille de fenêtre, %"
        L["How big every Tibo window is drawn, from 70 to 150; smaller when the screen has no room for it. On all your characters. Also /tibo scale."] = "La taille d'affichage de chaque fenêtre Tibo, de 70 à 150 ; plus petite si la fenêtre ne tient pas à l'écran. Sur tous vos personnages. Aussi avec /tibo scale."
        L["Theme"] = "Thème"
        L["How every Tibo window is drawn: dark, or classic as the game's own windows. Changing it offers to reload the interface. On all your characters. Also /tibo theme."] = "L'aspect de chaque fenêtre Tibo : sombre, ou classique comme les fenêtres du jeu. Le changer propose de recharger l'interface. Sur tous vos personnages. Aussi avec /tibo theme."
        L["Language"] = "Langue"
        L["The language every Tibo addon shows its texts in. Automatic: the game's. An addon with no texts in that language shows them in English. Changing it offers to reload the interface, after which it shows. On all your characters."] = "La langue dans laquelle chaque addon Tibo affiche ses textes. Automatique : celle du jeu. Un addon sans textes dans cette langue les affiche en anglais. La changer propose de recharger l'interface, après quoi elle s'affiche. Sur tous vos personnages."
        L["Automatic"] = "Automatique"
        L["Tour"] = "Visite guidée"
        L["The cards that show what each part of this window is for, as the first time it opened."] = "Les cartes qui montrent à quoi sert chaque partie de cette fenêtre, comme à sa première ouverture."
        L["Show"] = "Voir"

        -- Tour.lua: a tour's cards
        L["Skip"] = "Passer"
        L["Back"] = "Retour"
        L["Next"] = "Suivant"
        L["Done"] = "Terminé"
        L["%d of %d"] = "%d sur %d"
        L["Try it: %s"] = "Essayez : %s"
        L["Well done!"] = "Bravo !"

        -- Minimap.lua: the last line of a minimap button's tip
        L["Drag: move"] = "Glisser : déplacer"

        -- Check.lua: /tibo check
        L["TiboKit: /tibo check recorded %d widget methods from %d of %d widgets; failed: %s"] = "TiboKit : /tibo check a enregistré %d méthodes de widget de %d widgets sur %d ; en échec : %s"
        L["none"] = "aucun"
        L["TiboKit: /reload writes it to disk, where tools/check.sh reads it."] = "TiboKit : /reload l'écrit sur le disque, où tools/check.sh le lit."
        L["records the game's widget methods and how it places a window, for the offline checks; /reload to save"] = "enregistre les méthodes de widget du jeu et comment il place une fenêtre, pour les vérifications hors du jeu ; /reload pour l'enregistrer"
    elseif locale == "deDE" then
        -- Commands.lua: /tibo alone, and an unknown command
        L["|cffffd100TiboKit|r commands:"] = "|cffffd100TiboKit|r, Befehle:"
        L["TiboKit: no command \"%s\""] = "TiboKit: unbekannter Befehl \"%s\""

        -- Window.lua: /tibo scale, /tibo theme and the dialog after a theme change
        L["how big every Tibo window is drawn, in percent; a window shrinks further when the screen has no room for it"] = "wie groß jedes Tibo-Fenster dargestellt wird, in Prozent; ein Fenster wird noch kleiner, wenn es nicht auf den Bildschirm passt"
        L["TiboKit: /tibo scale <70-150> sets how big every Tibo window is drawn, in percent"] = "TiboKit: /tibo scale <70-150> legt fest, wie groß jedes Tibo-Fenster dargestellt wird, in Prozent"
        L["TiboKit: Tibo windows are drawn at %d%%"] = "TiboKit: Tibo-Fenster werden mit %d%% dargestellt"
        L["how every Tibo window is drawn: dark, or classic as the game's own windows"] = "wie jedes Tibo-Fenster dargestellt wird: dark, dunkel, oder classic, wie die eigenen Fenster des Spiels"
        L["TiboKit: /tibo theme dark or /tibo theme classic sets how every Tibo window is drawn"] = "TiboKit: /tibo theme dark oder /tibo theme classic legt fest, wie jedes Tibo-Fenster dargestellt wird"
        L["TiboKit: Tibo windows are drawn in the %s theme"] = "TiboKit: Tibo-Fenster werden im Design %s dargestellt"
        L["dark"] = "dunkel"
        L["classic"] = "klassisch"
        L["; a window opened before changes after /reload"] = "; ein schon geöffnetes Fenster ändert sich nach /reload"
        L["Tibo windows show the new theme after the interface reloads."] = "Tibo-Fenster zeigen das neue Design, sobald die Oberfläche neu geladen ist."
        L["Reload now"] = "Jetzt neu laden"
        L["Later"] = "Später"
        L["Tibo addons show the new language after the interface reloads."] = "Tibo-Addons zeigen die neue Sprache, sobald die Oberfläche neu geladen ist."
        -- the grip of a resizable window
        L["Drag: resize"] = "Ziehen: Größe ändern"
        L["Double-click: default size"] = "Doppelklick: Standardgröße"

        -- Widgets.lua: the look card, at the end of every addon's settings
        L["Look"] = "Aussehen"
        L["Window size, %"] = "Fenstergröße, %"
        L["How big every Tibo window is drawn, from 70 to 150; smaller when the screen has no room for it. On all your characters. Also /tibo scale."] = "Wie groß jedes Tibo-Fenster dargestellt wird, von 70 bis 150; kleiner, wenn es nicht auf den Bildschirm passt. Auf allen deinen Charakteren. Auch mit /tibo scale."
        L["Theme"] = "Design"
        L["How every Tibo window is drawn: dark, or classic as the game's own windows. Changing it offers to reload the interface. On all your characters. Also /tibo theme."] = "Wie jedes Tibo-Fenster dargestellt wird: dunkel, oder klassisch wie die eigenen Fenster des Spiels. Beim Ändern wird angeboten, die Oberfläche neu zu laden. Auf allen deinen Charakteren. Auch mit /tibo theme."
        L["Language"] = "Sprache"
        L["The language every Tibo addon shows its texts in. Automatic: the game's. An addon with no texts in that language shows them in English. Changing it offers to reload the interface, after which it shows. On all your characters."] = "Die Sprache, in der jedes Tibo-Addon seine Texte zeigt. Automatisch: die des Spiels. Ein Addon ohne Texte in dieser Sprache zeigt sie auf Englisch. Beim Ändern wird angeboten, die Oberfläche neu zu laden; danach wird sie gezeigt. Auf allen deinen Charakteren."
        L["Automatic"] = "Automatisch"
        L["Tour"] = "Rundgang"
        L["The cards that show what each part of this window is for, as the first time it opened."] = "Die Karten, die zeigen, wofür jeder Teil dieses Fensters da ist, wie beim ersten Öffnen."
        L["Show"] = "Zeigen"

        -- Tour.lua: a tour's cards
        L["Skip"] = "Überspringen"
        L["Back"] = "Zurück"
        L["Next"] = "Weiter"
        L["Done"] = "Fertig"
        L["%d of %d"] = "%d von %d"
        L["Try it: %s"] = "Probier es aus: %s"
        L["Well done!"] = "Gut gemacht!"

        -- Minimap.lua: the last line of a minimap button's tip
        L["Drag: move"] = "Ziehen: bewegen"

        -- Check.lua: /tibo check
        L["TiboKit: /tibo check recorded %d widget methods from %d of %d widgets; failed: %s"] = "TiboKit: /tibo check hat %d Widget-Methoden aus %d von %d Widgets aufgezeichnet; fehlgeschlagen: %s"
        L["none"] = "keine"
        L["TiboKit: /reload writes it to disk, where tools/check.sh reads it."] = "TiboKit: /reload schreibt es auf die Festplatte, wo tools/check.sh es liest."
        L["records the game's widget methods and how it places a window, for the offline checks; /reload to save"] = "zeichnet die Widget-Methoden des Spiels auf und wie es ein Fenster platziert, für die Prüfungen außerhalb des Spiels; /reload zum Speichern"
    end
end
ns.FillTexts(GetLocale and GetLocale())
