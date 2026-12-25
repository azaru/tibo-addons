-- The window's texts: English as written in the code, Spanish when the language of the Tibo addons
-- (TiboKit.Language: the player's choice, else the client's) is esES or esMX.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

local locale = TiboKit.Language()
if locale == "esES" or locale == "esMX" then
    L["Hekili priorities"] = "Prioridades de Hekili"
    L["Shows the Hekili priorities TiboHekiliPacks keeps up to date"] = "Muestra las prioridades de Hekili que TiboHekiliPacks mantiene al día"
    L["No priority of this character is managed here."] = "Ninguna prioridad de este personaje se gestiona aquí."
    L["%d managed priorities"] = "%d prioridades gestionadas"
    L["Not rebuilt on %s: %s. The previous one stays."] = "No se reconstruyó sobre %s: %s. Se queda la anterior."
    L["Rebuilt on %s, version %s."] = "Reconstruida sobre %s, versión %s."
    L["Rebuilt on %s, version %s (was %s)."] = "Reconstruida sobre %s, versión %s (antes %s)."
    L["The earlier %s is kept as %s: delete it in Hekili's options once you have compared them."] = "La prioridad anterior %s se conserva como %s: bórrala en las opciones de Hekili cuando las hayas comparado."
    L["Hekili added: %s"] = "Hekili ha añadido: %s"
    L["Hekili dropped: %s"] = "Hekili ha quitado: %s"
    L["Your edits put back: %d"] = "Ediciones tuyas reaplicadas: %d"
    L["Your edits in this priority: %d"] = "Ediciones tuyas en esta prioridad: %d"
    L["Waiting for you: %d"] = "Esperan tu decisión: %d"
    L["Discard my edits"] = "Descartar mis ediciones"
    L["Leaves this priority as generated: your edits to it are lost."] = "Deja esta prioridad como se genera: se pierden tus ediciones."
    L["%s, %s: Hekili changed this line after you edited it."] = "%s, %s: Hekili cambió esta línea después de que la editaras."
    L["%s, %s: the line you edited is no longer in Hekili's list."] = "%s, %s: la línea que editaste ya no está en la lista de Hekili."
    L["%s, %s: the line your added line followed is gone."] = "%s, %s: la línea a la que seguía tu línea añadida ya no está."
    L["%s: Hekili now has a list with the name of yours."] = "%s: Hekili tiene ahora una lista con el nombre de la tuya."
    L["%s, %s: which of Hekili's lines is the one you edited cannot be told."] = "%s, %s: no se puede saber cuál de las líneas de Hekili es la que editaste."
    L["%s, %s: you had deleted a line, and which of Hekili's it is now cannot be told. Nothing was deleted."] = "%s, %s: habías borrado una línea y no se puede saber cuál de las de Hekili es ahora. No se ha borrado nada."
    L["It was: %s"] = "Era: %s"
    L["Got it"] = "Entendido"
    L["Yours: %s"] = "La tuya: %s"
    L["Hekili's now: %s"] = "La de Hekili ahora: %s"
    L["Keep mine"] = "Mantener la mía"
    L["Use Hekili's"] = "Usar la de Hekili"
    L["Add mine at the end"] = "Añadir la mía al final"
    L["Drop it"] = "Descartarla"
    L["Immune targets"] = "Objetivos inmunes"
    L["No bleed is recommended on a target that was immune to it. A name leaves this list when the bleed lands on it."] =
        "No se recomienda un sangrado contra un objetivo que fue inmune a él. Un nombre sale de esta lista cuando el sangrado le entra."
    L["Forget"] = "Olvidar"
    L["off"] = "desactivada"
    L["%d lines"] = "%d líneas"

    -- Tour.lua, and its button (UI.lua)
    L["Tour"] = "Visita guiada"
    L["What each part of this window is for."] = "Para qué sirve cada parte de esta ventana."
    L["Your Hekili priorities"] = "Tus prioridades de Hekili"
    L["Hekili's own priorities, copied with a few changes. Hekili's stay as they are. There is a card here "
        .. "for each one your class has."] =
        "Las prioridades de Hekili, copiadas con algunos cambios. Las de Hekili se quedan como están. Aquí hay "
            .. "una tarjeta por cada una de tu clase."
    L["What they change"] = "Qué cambian"
    L["Against monsters they follow Hekili's list. Against an enemy player they switch by themselves to a "
        .. "stunlock, or, in Subtlety + PvP Death Mark, to a burst."] =
        "Contra monstruos siguen la lista de Hekili. Contra un jugador enemigo pasan solas a encadenar "
            .. "aturdimientos o, en Subtlety + PvP Death Mark, a hacer mucho daño de golpe."
    L["Righteous Fury is recommended also when you play alone, and Templar's Bulwark only at 40% health or "
        .. "less."] =
        "Righteous Fury se recomienda también cuando juegas a solas, y Templar's Bulwark solo con un 40% de salud "
            .. "o menos."
    L["Alone, it doesn't recommend Sunder Armor on a target about to die. In a group it is the same as "
        .. "Hekili's."] =
        "A solas, no recomienda Sunder Armor en un objetivo a punto de morir. En grupo es igual que la de Hekili."
    L["Use one"] = "Usar una"
    L["/hekili opens Hekili's options: go to your specialization and choose the priority by the name on its "
        .. "card."] =
        "/hekili abre las opciones de Hekili: ve a tu especialización y elige la prioridad por el nombre que "
            .. "tiene su tarjeta."
    L["When Hekili updates"] = "Cuando Hekili se actualiza"
    L["The copy is made again from the new version. The card says which one, and what actions Hekili added "
        .. "or dropped, until you close the window."] =
        "La copia se rehace desde la versión nueva. La tarjeta dice cuál es y qué acciones ha añadido o quitado "
            .. "Hekili, hasta que cierras la ventana."
    L["Your own edits"] = "Tus cambios"
    L["Change a priority in Hekili's options as you like: your edits go back by themselves after each "
        .. "update. Discard my edits leaves it as it came."] =
        "Modifica una prioridad en las opciones de Hekili a tu gusto: tus cambios vuelven solos después de cada "
            .. "actualización. Descartar mis ediciones la deja como venía."
    L["When one can't go back"] = "Cuando uno no puede volver"
    L["If Hekili changed the same line as you, the card shows both: Keep mine puts yours back, Use Hekili's "
        .. "leaves the new one. Nothing is lost until you choose."] =
        "Si Hekili cambió la misma línea que tú, la tarjeta enseña las dos: Mantener la mía recupera la tuya, "
            .. "Usar la de Hekili deja la nueva. No se pierde nada hasta que eliges."
    L["Targets immune to bleeds"] = "Objetivos inmunes a sangrados"
    L["The first time a target is immune to Garrote or Rupture, its name is kept and that bleed isn't "
        .. "recommended on it again. They show here, each with Forget."] =
        "La primera vez que un objetivo es inmune a Garrote o Rupture, se guarda su nombre y ese sangrado no se "
            .. "le vuelve a recomendar. Salen aquí, cada uno con Olvidar."
    L["Does it need you?"] = "¿Te necesita?"
    L["Here, how many edits wait for your answer. The window opens by itself, out of combat, when there is "
        .. "something to tell you."] =
        "Aquí, cuántos cambios esperan tu respuesta. La ventana se abre sola, fuera de combate, cuando hay algo "
            .. "que contarte."
end
