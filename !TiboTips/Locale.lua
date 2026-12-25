-- TiboTips' texts: English as written in the code, Spanish when the language
-- of the Tibo addons (TiboKit.Language: the player's choice, else the
-- client's) is esES or esMX.
-- Folder names, the registration functions' names and the tooltip kinds'
-- names (Enum.TooltipDataType's) are shown as they are.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

local locale = TiboKit.Language()
if locale == "esES" or locale == "esMX" then
    L["All of the text is selected: press Ctrl+C (Cmd+C on macOS) to copy it."] =
        "Todo el texto está seleccionado: pulsa Ctrl+C (Cmd+C en macOS) para copiarlo."
    L["%s, on, %d registered: %s."] = "%s, activado, funciones registradas: %d (%s)."
    L["%s, off, %d registered: %s."] = "%s, desactivado, funciones registradas: %d (%s)."
    L["%s, on, nothing registered this session."] = "%s, activado, nada registrado en esta sesión."
    L["%s, off, nothing registered this session."] = "%s, desactivado, nada registrado en esta sesión."
    L["No addon has registered a tooltip callback."] = "Ningún addon ha registrado una función de tooltip."
    L["%d registered by no addon that could be named, left untouched (TiboTipsDB.probe after a /reload)."] =
        "Registros de ningún addon que se pudiera nombrar, sin tocar: %d (TiboTipsDB.probe tras un /reload)."
    L["%d registered by the game, left untouched."] = "Registros del juego, sin tocar: %d."
    L["Addons loaded before this one: %s."] = "Addons cargados antes que este: %s."
    L["none"] = "ninguno"
    L["wrapped"] = "envuelta"
    L["missing"] = "no existe"
    L["no TooltipDataProcessor"] = "sin TooltipDataProcessor"
    L["failed: %s"] = "falló: %s"
    L["not read: %s"] = "no leído: %s"
    L["%s is off from the next tooltip."] = "%s queda desactivado desde el próximo tooltip."
    L["%s is on from the next tooltip."] = "%s queda activado desde el próximo tooltip."
    L["No addon called %s has registered a tooltip callback."] =
        "Ningún addon llamado %s ha registrado una función de tooltip."
    L["/tibotips opens the window; /tibotips off <folder> and /tibotips on <folder> switch one addon;"
        .. " /tibotips minimap shows or hides the minimap button; /tibotips report shows this report."] =
        "/tibotips abre la ventana; /tibotips off <carpeta> y /tibotips on <carpeta> activan o desactivan un addon;"
        .. " /tibotips minimap muestra u oculta el botón del minimapa; /tibotips report muestra este informe."
    L["every tooltip"] = "todos los tooltips"
    L["Adds to %s"] = "Añade a %s"
    L["Adds to %s, and changes the game's own lines"] = "Añade a %s y cambia las líneas del propio juego"
    L["Changes the game's own lines"] = "Cambia las líneas del propio juego"
    L["Changes apply from the next tooltip."] = "Los cambios se aplican desde el próximo tooltip."
    L["Items"] = "Objetos"
    L["Addons that add to item tooltips"] = "Addons que añaden a los tooltips de objetos"
    L["Last item you hovered: who added what"] = "Último objeto señalado: quién añadió qué"
    L["Hover an item with this window open and it shows here."] =
        "Pasa el ratón por un objeto con esta ventana abierta y aparecerá aquí."
    L["Units"] = "Unidades"
    L["Addons that add to unit tooltips"] = "Addons que añaden a los tooltips de unidades"
    L["Last unit you hovered: who added what"] = "Última unidad señalada: quién añadió qué"
    L["Hover a player or a creature with this window open and it shows here."] =
        "Pasa el ratón por un jugador o una criatura con esta ventana abierta y aparecerá aquí."
    L["Spells"] = "Hechizos"
    L["Addons that add to spell tooltips"] = "Addons que añaden a los tooltips de hechizos"
    L["Last spell you hovered: who added what"] = "Último hechizo señalado: quién añadió qué"
    L["Hover a spell with this window open and it shows here."] =
        "Pasa el ratón por un hechizo con esta ventana abierta y aparecerá aquí."
    L["World objects"] = "Elementos del mundo"
    L["Addons that add to world object tooltips"] = "Addons que añaden a los tooltips de elementos del mundo"
    L["Last world object you hovered: who added what"] = "Último elemento señalado: quién añadió qué"
    L["Hover a chest, a herb or a mailbox with this window open and it shows here."] =
        "Pasa el ratón por un cofre, una hierba o un buzón con esta ventana abierta y aparecerá aquí."
    L["Other"] = "Otros"
    L["Addons that add to other tooltips"] = "Addons que añaden a otros tooltips"
    L["Last other tooltip you saw: who added what"] = "Último tooltip de otro tipo: quién añadió qué"
    L["Open any other tooltip (a currency, a mount...) with this window open and it shows here."] =
        "Abre cualquier otro tooltip (una moneda, una montura...) con esta ventana abierta y aparecerá aquí."
    L["Game's own lines"] = "Líneas del juego"
    L["Addons that change the game's own lines"] = "Addons que cambian las líneas del propio juego"
    L["What these addons do"] = "Qué hacen estos addons"
    L["These addons change or hide lines the game itself writes, on any kind of tooltip, as it is built."
        .. " Switched off, the game's own lines come back from the next tooltip. Which lines each one changes"
        .. " cannot be shown here."] =
        "Estos addons cambian u ocultan líneas que escribe el propio juego, en cualquier tipo de tooltip, mientras"
        .. " se construye. Desactivados, las líneas del juego vuelven desde el próximo tooltip. Qué líneas cambia"
        .. " cada uno no se puede mostrar aquí."
    L["%s, partly off (%s), %d registered: %s."] = "%s, desactivado en parte (%s), funciones registradas: %d (%s)."
    L["Off"] = "Desactivado"
    L["Changes or hides the game's own lines"] = "Cambia u oculta líneas del propio juego"
    L["On every kind of tooltip"] = "En todos los tipos de tooltip"
    L["Nothing hovered yet"] = "Aún no se ha señalado nada"
    L["Not on this tooltip"] = "No está en este tooltip"
    L["1 line on this tooltip"] = "1 línea en este tooltip"
    L["%d lines on this tooltip"] = "%d líneas en este tooltip"
    L["Off when this tooltip was shown"] = "Desactivado cuando se mostró este tooltip"
    L["Nothing on this tooltip"] = "Nada en este tooltip"
    L["Turns this addon's changes to the game's own lines on or off, from the next tooltip."] =
        "Activa o desactiva los cambios de este addon en las líneas del propio juego, desde el próximo tooltip."
    L["Turns what this addon adds to this kind of tooltip on or off, from the next tooltip."] =
        "Activa o desactiva lo que este addon añade a este tipo de tooltip, desde el próximo tooltip."
    L["(hidden by the game)"] = "(oculto por el juego)"
    L["Added by other means: cannot be switched here"] = "Añadido por otros medios: no se cambia aquí"
    L["%s · off"] = "%s · desactivado"
    L["%s · stopped with an error"] = "%s · se detuvo con un error"
    L["1 addon adds to your tooltips"] = "1 addon añade a tus tooltips"
    L["%d addons add to your tooltips"] = "%d addons añaden a tus tooltips"
    L["1 off"] = "1 desactivado"
    L["%d off"] = "%d desactivados"
    L["%d of %d"] = "%d de %d"
    L["Report"] = "Informe"
    L["Older"] = "Anterior"
    L["The tooltip you saw before this one."] = "El tooltip que viste antes de este."
    L["Newer"] = "Siguiente"
    L["The tooltip you saw after this one."] = "El tooltip que viste después de este."
    L["Up to 8 of each kind are kept: < and > walk through them."] =
        "Se guardan hasta 8 de cada tipo: < y > los recorren."
    L["Every addon and every line is on from the next tooltip."] =
        "Todos los addons y todas las líneas quedan activados desde el próximo tooltip."
    L["All on"] = "Activar todos"
    L["Turns every addon on again, for every kind of tooltip, and shows every hidden line, from the next tooltip."
        .. " Lines that wait for a key, and the order you set, stay."] =
        "Vuelve a activar todos los addons, en todos los tipos de tooltip, y muestra todas las líneas ocultas, desde"
        .. " el próximo tooltip. Las líneas que esperan una tecla, y el orden que hayas puesto, se quedan."
    L["1 hidden"] = "1 oculta"
    L["%d hidden"] = "%d ocultas"
    L["1 line hidden"] = "1 línea oculta"
    L["%d lines hidden"] = "%d líneas ocultas"
    L["Hidden: this line of %s is taken off every tooltip, from the next one."] =
        "Oculta: esta línea de %s se quita de todos los tooltips, desde el próximo."
    L["Shown. Untick to take this line of %s off every tooltip, from the next one."] =
        "Visible. Desmárcala para quitar esta línea de %s de todos los tooltips, desde el próximo."
    L["A line is known by its exact text."] = "Una línea se reconoce por su texto exacto."
    L["A line is hidden by its exact text: one that changes, such as a name or a quest, is hidden only with that"
        .. " text."] =
        "Una línea se oculta por su texto exacto: una que cambia, como un nombre o una misión, solo se oculta con ese"
        .. " texto."
    L["The minimap button is shown."] = "El botón del minimapa se muestra."
    L["The minimap button is hidden: /tibotips minimap shows it again."] =
        "El botón del minimapa queda oculto: /tibotips minimap lo vuelve a mostrar."
    L["Click: open or close the window"] = "Clic: abrir o cerrar la ventana"
    L["Right-click: the report"] = "Clic derecho: el informe"
    L["What this session saw, as text to copy: every addon's registrations, the game's, and whether the wrapping"
        .. " worked."] =
        "Lo visto en esta sesión, como texto para copiar: los registros de cada addon, los del juego y si el"
        .. " envoltorio funcionó."
    -- Keys, rules and order
    L["Ctrl"] = "Ctrl"
    L["Alt"] = "Alt"
    L["Shift"] = "Mayús"
    L["Left Ctrl"] = "Ctrl izq."
    L["Right Ctrl"] = "Ctrl der."
    L["Left Alt"] = "Alt izq."
    L["Right Alt"] = "Alt der."
    L["Left Shift"] = "Mayús izq."
    L["Right Shift"] = "Mayús der."
    L["on"] = "activado"
    L["off"] = "desactivado"
    L["Behind a key: %s, the line \"%s\", only while %s is held."] =
        "Tras una tecla: %s, la línea \"%s\", solo mientras pulses %s."
    L["Behind a key: %s, every kind, only while %s is held."] =
        "Tras una tecla: %s, todos los tipos, solo mientras pulses %s."
    L["Behind a key: %s, %s, only while %s is held."] = "Tras una tecla: %s, %s, solo mientras pulses %s."
    L["No rule waits for a key."] = "Ninguna regla espera una tecla."
    L["Addons' order in tooltips: %s."] = "Orden de los addons en los tooltips: %s."
    L["Addons' order in tooltips: as they come."] = "Orden de los addons en los tooltips: según llegan."
    L["Order of %s's lines: %s."] = "Orden de las líneas de %s: %s."
    L["Hide repeated lines: %s."] = "Ocultar líneas repetidas: %s."
    L["Merge blank lines: %s."] = "Juntar líneas en blanco: %s."
    L["Hint for lines behind a key: %s."] = "Aviso de líneas tras una tecla: %s."
    L["1 repeated"] = "1 repetida"
    L["%d repeated"] = "%d repetidas"
    L["%d with %s"] = "%d con %s"
    L["Shown only while %s is held."] = "Se muestra solo mientras pulses %s."
    L["%d behind a key"] = "%d tras una tecla"
    L["Always show"] = "Mostrar siempre"
    L["Only while %s is held"] = "Solo mientras pulses %s"
    L["Only the left or the right key:"] = "Solo la tecla izquierda o la derecha:"
    L["Never show"] = "No mostrar nunca"
    L["Move up"] = "Subir"
    L["Move down"] = "Bajar"
    L["repeated"] = "repetida"
    L["Right-click: only while a key is held, or never."] = "Clic derecho: solo mientras pulses una tecla, o nunca."
    L["Shown only while %s is held. A click hides it."] = "Se muestra solo mientras pulses %s. Un clic la oculta."
    L["Hidden here as it repeats a line above it (Options: Hide repeated lines)."] =
        "Oculta aquí porque repite una línea anterior (Opciones: Ocultar líneas repetidas)."
    L["Right-click: only while a key is held, never, or move it. Drag the line to move it."] =
        "Clic derecho: solo mientras pulses una tecla, nunca, o moverla. Arrastra la línea para moverla."
    L["Drag it to move this addon's lines among the others'. Right-click: only while a key is held, never, or move"
        .. " it."] =
        "Arrástralo para mover las líneas de este addon entre las de los demás. Clic derecho: solo mientras pulses"
        .. " una tecla, nunca, o moverlo."
    L["Right-click a switch or a line for more choices; drag a line, or an addon's name, to move it."] =
        "Clic derecho en un interruptor o una línea para más opciones; arrastra una línea, o el nombre de un addon,"
        .. " para moverlo."
    -- Options
    L["Options"] = "Opciones"
    L["Signing each addon's lines, repeated and blank lines, the hint for lines behind a key, the minimap button and"
        .. " the look of every Tibo window."] =
        "Firmar las líneas de cada addon, líneas repetidas y en blanco, el aviso de líneas tras una tecla, el botón"
        .. " del minimapa y el aspecto de todas las ventanas Tibo."
    L["In tooltips"] = "En los tooltips"
    L["Sign each addon's lines"] = "Firmar las líneas de cada addon"
    L["A line with the addon's name, in its colour, under its lines."] =
        "Una línea con el nombre del addon, en su color, bajo sus líneas."
    L["Hide repeated lines"] = "Ocultar líneas repetidas"
    L["A line that repeats one above it is hidden."] = "Se oculta una línea que repite otra anterior."
    L["Merge blank lines"] = "Juntar líneas en blanco"
    L["Empty lines in a row show as one."] = "Varias líneas vacías seguidas se muestran como una."
    L["Show a hint for lines behind a key"] = "Avisar de líneas tras una tecla"
    L["The first line shows, say, Ctrl +2 while lines wait for it."] =
        "La primera línea muestra, por ejemplo, Ctrl +2 mientras haya líneas esperándola."
    L["Minimap button"] = "Botón del minimapa"
    L["Click: this window. Right-click: the report."] = "Clic: esta ventana. Clic derecho: el informe."

    -- Tour.lua
    L["Welcome to TiboTips"] = "Te damos la bienvenida a TiboTips"
    L["Leave this window open and point at anything: its tooltip shows here, each addon's lines under its "
        .. "name and in its colour."] =
        "Deja esta ventana abierta y pasa el ratón por cualquier cosa: su tooltip sale aquí, con las líneas de "
            .. "cada addon bajo su nombre y en su color."
    L["point at an item in your bags."] = "pasa el ratón por un objeto de tus bolsas."
    L["A line you don't want"] = "Una línea que no quieres"
    L["Untick it, and it's gone from every tooltip from the next one on. Here it stays, struck through, to "
        .. "tick it back."] =
        "Desmárcala y desaparece de todos los tooltips a partir del próximo. Aquí sigue, tachada, para volver a "
            .. "marcarla."
    L["In your order"] = "En tu orden"
    L["Drag a line up or down, or an addon's name to move all its lines. What matters most to you can go "
        .. "first."] =
        "Arrastra una línea arriba o abajo, o el nombre de un addon para mover todas las suyas. Lo que más te "
            .. "importe puede ir primero."
    L["A whole addon"] = "Un addon entero"
    L["Its switch takes everything it adds off this kind of tooltip. Under its name, how many lines it put "
        .. "in the one on the right."] =
        "Su interruptor quita todo lo que añade a este tipo de tooltip. Bajo su nombre, cuántas líneas puso en el "
            .. "de la derecha."
    L["Only when you ask"] = "Solo cuando lo pidas"
    L["Right-click an addon or a line and choose Ctrl, Alt or Shift: it hides, and comes back while you "
        .. "hold that key. Good for what you only check now and then."] =
        "Haz clic derecho en un addon o una línea y elige Ctrl, Alt o Mayús: se oculta, y vuelve mientras "
            .. "mantienes esa tecla. Va bien para lo que solo miras de vez en cuando."
    L["The ones before"] = "Los anteriores"
    L["The last 8 tooltips of each kind are kept: go back to one without looking for the item again."] =
        "Se guardan los 8 últimos tooltips de cada tipo: vuelve a uno sin buscar otra vez el objeto."
    L["Each kind apart"] = "Cada tipo por separado"
    L["Items, units, spells... An addon you switch off on items goes on adding its lines to the others."] =
        "Objetos, unidades, hechizos... Un addon que desactivas en los objetos sigue añadiendo sus líneas a los "
            .. "demás."
    L["open another tab."] = "abre otra pestaña."
    L["Tidier tooltips"] = "Tooltips más limpios"
    L["Options can hide repeated lines, merge blank ones and sign each addon's lines with its name. This "
        .. "tour is there too, in Look."] =
        "Opciones puede ocultar líneas repetidas, juntar las que están en blanco y firmar las de cada addon con "
            .. "su nombre. Esta visita también está ahí, en Aspecto."
    L["Something looks wrong?"] = "¿Algo se ve mal?"
    L["Report has what each addon did to your tooltips, as text ready to copy: send it to the addon's author."] =
        "Informe tiene lo que cada addon ha hecho en tus tooltips, como texto listo para copiar: envíaselo al "
            .. "autor del addon."
    L["Start over"] = "Empezar de cero"
    L["All on brings back every addon and every line you hid. What waits for a key, and your order, stay."] =
        "Activar todos recupera todos los addons y todas las líneas que ocultaste. Lo que espera una tecla y tu "
            .. "orden se quedan."
end
