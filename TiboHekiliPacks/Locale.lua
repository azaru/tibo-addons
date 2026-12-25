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
    L["Copies of Hekili's own with changes on top, rebuilt when Hekili updates them. Choose one by its name in Hekili's options."] =
        "Copias de las de Hekili con cambios encima, que se rehacen cuando Hekili las actualiza. Elige una por su nombre en las opciones de Hekili."
    L["Your own edits"] = "Tus cambios"
    L["Change them in Hekili as you like: your edits are put back after each rebuild. If one can't be, its card asks you."] =
        "Modifícalas en Hekili a tu gusto: tus cambios se recuperan cada vez que se rehacen. Si uno no puede, su tarjeta te pregunta."
    L["What waits for you"] = "Lo que te espera"
    L["How many edits need your answer. The window opens by itself when there is something new."] =
        "Cuántos cambios esperan tu respuesta. La ventana se abre sola cuando hay novedades."
end
