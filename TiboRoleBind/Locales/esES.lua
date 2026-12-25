-- Spanish window texts (esES and esMX clients).
-- License: GPL-3.0-or-later.
local _, ns = ...
ns.LOCALES = ns.LOCALES or {}

-- Role names are printed on 58px keycaps: keep every word at 9 letters or
-- fewer so it wraps instead of being cut.
ns.LOCALES.esES = {
    ["role.interrupt"] = "Corte",
    ["role.pet_attack"] = "Mascota ataca",
    ["role.pet_back"] = "Mascota vuelve",
    ["desc.pet_attack"] = "Manda a tu mascota contra tu objetivo sin lanzar nada tú.",
    ["desc.pet_back"] = "Llama a tu mascota para que te siga.",
    ["Pet: attack"] = "Atacar",
    ["Pet: follow"] = "Seguir",
    ["role.stun_main"] = "Aturdir",
    ["role.cc_quick"] = "CC rápido",
    ["role.defensive_major"] = "Defensa mayor",
    ["role.panic"] = "Pánico",
    ["role.mobility"] = "Movilidad",
    ["role.cc_long"] = "CC largo",
    ["role.defensive_minor"] = "Defensa menor",
    ["role.potion"] = "Poción",
    ["role.builder"] = "Generador",
    ["role.finisher"] = "Remate",
    ["role.maintain_buff"] = "Beneficio",
    ["role.dot"] = "DoT",
    ["role.opener"] = "Apertura",
    ["role.aoe"] = "Área",
    ["role.cd_offensive"] = "CD ofensivo",
    ["role.utility"] = "Utilidad",
    ["role.self_heal_ooc"] = "Autocura",
    ["role.mount"] = "Montura",
    ["role.extra_1"] = "Libre 1",
    ["role.extra_2"] = "Libre 2",
    ["role.extra_3"] = "Libre 3",
    ["role.extra_4"] = "Libre 4",
    ["role.extra_5"] = "Libre 5",
    ["role.extra_6"] = "Libre 6",
    ["role.extra_7"] = "Libre 7",
    ["role.extra_8"] = "Libre 8",
    ["role.extra_9"] = "Libre 9",
    ["role.extra_10"] = "Libre 10",
    ["role.extra_11"] = "Libre 11",
    ["role.extra_12"] = "Libre 12",
    ["role.extra_13"] = "Libre 13",
    ["role.extra_14"] = "Libre 14",
    ["role.extra_15"] = "Libre 15",
    ["role.zoom_in"] = "Zoom +",
    ["role.zoom_out"] = "Zoom -",

    ["desc.interrupt"] = "Corta el lanzamiento del enemigo.",
    ["desc.stun_main"] = "Tu aturdimiento principal.",
    ["desc.cc_quick"] = "Control instantáneo y corto.",
    ["desc.defensive_major"] = "Defensivo grande, con reutilización larga.",
    ["desc.panic"] = "Botón de emergencia.",
    ["desc.mobility"] = "Velocidad, o llegar al objetivo.",
    ["desc.cc_long"] = "Control de masas largo.",
    ["desc.defensive_minor"] = "Defensivo pequeño y frecuente.",
    ["desc.potion"] = "Una poción u otro objeto: elígelo en la pestaña Roles.",
    ["desc.builder"] = "Ataque principal, el que más pulsas.",
    ["desc.finisher"] = "Gasta recursos o pega fuerte.",
    ["desc.maintain_buff"] = "Beneficio que mantienes activo.",
    ["desc.dot"] = "Daño en el tiempo.",
    ["desc.opener"] = "Con lo que empiezas un combate.",
    ["desc.aoe"] = "Daño en área.",
    ["desc.cd_offensive"] = "Reutilización ofensiva.",
    ["desc.utility"] = "Utilidad de la clase.",
    ["desc.self_heal_ooc"] = "Curación entre combates.",
    ["desc.mount"] = "Tu montura: arrástrala desde la colección, o su objeto desde las bolsas, a la pestaña Roles.",
    ["desc.extra_1"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.extra_2"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.extra_3"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.extra_4"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.extra_5"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.extra_6"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.extra_7"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.extra_8"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.extra_9"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.extra_10"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.extra_11"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.extra_12"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.extra_13"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.extra_14"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.extra_15"] = "Hueco libre: el hechizo, objeto o macro que elijas en la pestaña Roles.",
    ["desc.zoom_in"] = "Acerca la cámara.",
    ["desc.zoom_out"] = "Aleja la cámara.",
    ["Zoom in"] = "Acercar cámara",
    ["Zoom out"] = "Alejar cámara",

    ["gear.dagger"] = "Daga en la mano principal",
    ["gear.shield"] = "Escudo equipado",
    ["automatic"] = "automático",
    ["not detected"] = "sin detectar",
    ["yes"] = "sí",
    ["no"] = "no",
    ["Needs: %s."] = "Necesita: %s.",

    ["target.default"] = "normal",
    ["target.player"] = "yo",
    ["target.focus"] = "foco",
    ["target.mouseover"] = "bajo el cursor",

    -- Tabs and shared controls
    ["Keyboard"] = "Teclado",
    ["Mouse"] = "Ratón",
    ["Roles"] = "Roles",
    ["Share"] = "Compartir",
    ["General"] = "General",
    ["In combat: key changes apply when combat ends."] = "En combate: los cambios de teclas se aplican al salir del combate.",
    ["TiboRoleBind: waiting for combat to end"] = "TiboRoleBind: esperando a salir de combate",
    ["This character"] = "Este personaje",
    ["Whole account"] = "Toda la cuenta",
    ["Keybinds"] = "Teclas",
    ["TiboRoleBind's keys work on this character. Off gives every key back to your own bindings."] =
        "Las teclas de TiboRoleBind funcionan en este personaje. Apagado devuelve cada tecla a tus propios atajos.",
    ["On-screen overlay"] = "Visor en pantalla",
    ["The icons that show what each key casts while you play."] =
        "Los iconos que enseñan qué lanza cada tecla mientras juegas.",
    ["Overlay position"] = "Posición del visor",
    ["Puts the overlay back under the middle of the screen. You move it by dragging its \"TiboRoleBind\" label."] =
        "Devuelve el visor a debajo del centro de la pantalla. Se mueve arrastrando su etiqueta \"TiboRoleBind\".",
    ["Overlay order"] = "Orden del visor",
    ["Which group is drawn on the left. Mouse first suits a left-handed mouse."] =
        "Qué grupo se dibuja a la izquierda. El ratón primero va mejor para zurdos.",
    ["Second layer"] = "Segunda capa",
        ["The modifier of the second set of keys (free slots 9 to 15 and the mount). Changing it moves those keys to the new one. On all your characters."] =
        "El modificador del segundo juego de teclas (huecos libres 9 a 15 y la montura). Al cambiarlo, esas teclas pasan al nuevo. En todos tus personajes.",
    ["Modifier keys"] = "Teclas modificadoras",
    ["Which modifiers get a small cell on the overlay. It lights up while held and when the recommended spell needs it."] =
        "Qué modificadores tienen casilla en el visor. Se enciende al mantenerlo y cuando el hechizo recomendado lo pide.",
    ["Movement keys"] = "Teclas de movimiento",
    ["Draws your movement keys on the overlay as dim empty cells, so you can see where your hand rests."] =
        "Dibuja tus teclas de movimiento en el visor como casillas vacías y tenues, para ver dónde descansa la mano.",
    ["Cursor first"] = "Cursor primero",
    ["Interrupts, long control and friendly spells go to the unit under the cursor when there is one, and to your target otherwise."] =
        "Cortes, control largo y hechizos amistosos van a la unidad bajo el cursor cuando la hay, y si no a tu objetivo.",
    ["Mouse wheel"] = "Rueda del ratón",
        ["Inverted swaps wheel up and wheel down, for systems that scroll the other way round (macOS natural scrolling). On all your characters."] =
        "Invertida intercambia rueda arriba y rueda abajo, para sistemas que desplazan al revés (desplazamiento natural de macOS). En todos tus personajes.",
    ["Normal"] = "Normal",
    ["Inverted"] = "Invertida",
    ["Minimap button"] = "Botón del minimapa",
    ["Left-click opens this window; right-click shows or hides the overlay."] =
        "Clic izquierdo abre esta ventana; clic derecho muestra u oculta el visor.",
    ["Key template"] = "Plantilla de teclas",
    ["Puts every role back on its default key, for all characters. Undo brings your layout back."] =
        "Devuelve cada rol a su tecla por defecto, en todos los personajes. Deshacer recupera tu distribución.",
    ["On"] = "Encendido",
    ["Off"] = "Apagado",
    ["Shown"] = "Visible",
    ["Hidden"] = "Oculto",
    ["Reset position"] = "Recolocar",
    ["Mouse, keyboard"] = "Ratón, teclado",
    ["Keyboard, mouse"] = "Teclado, ratón",
    ["Reset to default"] = "Restablecer",
    ["Click again to confirm"] = "Pulsa otra vez para confirmar",
    ["Left-click: settings"] = "Clic izquierdo: ajustes",
    ["TiboRoleBind check"] = "Comprobación de TiboRoleBind",
    ["Open or close TiboRoleBind"] = "Abrir o cerrar TiboRoleBind",
    ["All of the text is selected: press Ctrl+C (Cmd+C on macOS) to copy it."] =
        "Todo el texto está seleccionado: pulsa Ctrl+C (Cmd+C en macOS) para copiarlo.",
    ["TiboRoleBind: run the check out of combat."] = "TiboRoleBind: lanza la comprobación fuera de combate.",
    ["TiboRoleBind has its own window. Type /trb or use the button below."] =
        "TiboRoleBind tiene su propia ventana. Escribe /trb o usa el botón de abajo.",
    ["Right-click: overlay on or off"] = "Clic derecho: mostrar u ocultar el visor",
    ["Role on another layer"] = "Con rol en otra capa",
    ["An overlay on screen shows what each key casts. Drag its \"TiboRoleBind\" label to move it."] =
        "Un visor en pantalla enseña qué lanza cada tecla. Arrastra su etiqueta \"TiboRoleBind\" para moverlo.",
    ["Holding %s gives a second set of keys. The General tab can move it to another modifier."] =
        "Manteniendo %s hay un segundo juego de teclas. La pestaña General lo cambia a otro modificador.",
    ["A key TiboRoleBind uses does only what the overlay shows: nothing while its role has no spell on this character, and nothing with a modifier it has no spell on."] =
        "Una tecla que TiboRoleBind usa hace solo lo que enseña el visor: nada mientras su rol no tenga hechizo en este personaje, y nada con un modificador en el que no tenga hechizo.",
    ["Your own game keybinds on those keys do nothing while TiboRoleBind is on. The General tab lists them, and \"Empty keys\" there gives them back."] =
        "Tus atajos del juego en esas teclas no hacen nada mientras TiboRoleBind está encendido. La pestaña General los lista, y \"Teclas vacías\" ahí te los devuelve.",
    ["Empty keys"] = "Teclas vacías",
    ["Where the overlay shows a used key empty, it does nothing. Left to the game, your own keybind or the key's plain spell runs there."] =
        "Donde el visor enseña vacía una tecla usada, no hace nada. Dejadas al juego, ahí actúa tu atajo o el hechizo de la tecla sola.",
    ["Left to the game"] = "Dejadas al juego",
    ["Do nothing"] = "No hacen nada",
    ["Keys with the overlay"] = "Teclas con el visor",
    ["On, hiding the overlay also turns TiboRoleBind's keys off on that character, and showing it turns them on again."] =
        "Encendido, ocultar el visor apaga también las teclas de TiboRoleBind en ese personaje, y enseñarlo las vuelve a encender.",
    ["%s first"] = "%s primero",
    ["In stealth, your opener and strike keys cast %s first, in the same press, while your target is an enemy that is neither a player nor a player's pet. The keys follow your target out of combat only."] =
        "En sigilo, las teclas de apertura y de golpe lanzan antes %s, en la misma pulsación, si tu objetivo es un enemigo que no es un jugador ni la mascota de uno. Las teclas solo siguen al objetivo fuera de combate.",
    ["This mouse needs some buttons assigned in its own software first: the Mouse tab says which."] =
        "Este ratón necesita que asignes antes algunos botones en su programa: la pestaña Ratón dice cuáles.",
    ["Undo"] = "Deshacer",
    ["Also on: %s"] = "También en: %s",
    ["Now casts: %s"] = "Ahora lanza: %s",
    ["TiboRoleBind: the second layer is now on %s."] = "TiboRoleBind: la segunda capa está ahora en %s.",
    ["Modifier:"] = "Modificador:",
    ["Rotation"] = "Rotación",
    ["Reaction"] = "Reacción",
    ["Defense and utility"] = "Defensa y utilidad",
    ["Free slots"] = "Huecos libres",
    ["Pet"] = "Mascota",
    ["Remove"] = "Quitar",
    ["No role assigned."] = "Sin rol asignado.",
    ["%s is not assigned on this layer. Select a key, then choose it."] =
        "%s no está asignado en esta capa. Selecciona una tecla y luego elígelo.",
    ["Select a key or a mouse button."] = "Selecciona una tecla o un botón del ratón.",
    ["Select a key and choose its role below, or drag a spell or an item onto a key."] =
        "Selecciona una tecla y elige su rol abajo, o arrastra a una tecla un hechizo o un objeto.",
    ["Choose what each role casts on this character: a spell, an item or your own macro."] =
        "Elige qué lanza cada rol en este personaje: un hechizo, un objeto o tu propia macro.",
    ["How the on-screen overlay looks and what it shows."] =
        "Cómo se ve el visor en pantalla y qué muestra.",
    ["Send your key layout to another player, or load theirs."] =
        "Pasa tu distribución de teclas a otro jugador, o carga la suya.",
    ["Settings for this character and for the whole account."] =
        "Ajustes de este personaje y de toda la cuenta.",
    ["That key cannot be used: pick another one."] =
        "Esa tecla no se puede usar: elige otra.",
    ["Done: %s now casts it, on this character only. Change it again in the Roles tab."] =
        "Hecho: %s lanza eso ahora, solo en este personaje. Se cambia otra vez en la pestaña Roles.",
    ["No free slot is left for this key. Empty one in the Roles tab, or give the key a role first."] =
        "No queda ningún hueco libre para esta tecla. Vacía uno en la pestaña Roles, o dale antes un rol a la tecla.",
    ["To make this key cast something else, drag onto it a spell from your spellbook, an item from your bags or one you have equipped (a trinket)."] =
        "Para que esta tecla lance otra cosa, arrastra hasta ella un hechizo del libro, un objeto de la bolsa o uno que lleves equipado (un abalorio).",
    ["Choose what it casts..."] = "Elegir qué lanza...",
    ["No modifier"] = "Sin modificador",
    ["Rank: %s"] = "Rango: %s",
    ["highest (%d)"] = "el más alto (%d)",
    ["Target: %s"] = "Objetivo: %s",
    ["Calibrate keys"] = "Calibrar teclas",
    ["Keyboard: %s"] = "Teclado: %s",
    ["English US (ANSI)"] = "Inglés EE. UU. (ANSI)",
    ["English UK (ISO)"] = "Inglés Reino Unido (ISO)",
    ["French (AZERTY)"] = "Francés (AZERTY)",
    ["German (QWERTZ)"] = "Alemán (QWERTZ)",
    ["Press the physical key labelled  %s  (Esc cancels)."] =
        "Pulsa la tecla física marcada como  %s  (Esc cancela).",
    ["TiboRoleBind: calibration is not available in combat."] =
        "TiboRoleBind: no se puede calibrar en combate.",

    -- Legend and tooltips
    ["Assigned"] = "Asignada",
    ["Role without a spell"] = "Rol sin hechizo",
    ["Unassigned"] = "Sin asignar",
    ["Key name unknown (calibrate it)"] = "Tecla sin nombre conocido (calíbrala)",
    ["Unused button"] = "Botón sin uso",
    ["Needs %s assigned in the mouse software"] = "Hay que asignarle %s en el software del ratón",
    ["empty"] = "vacío",
    ["The chosen spell is not known by this character."] =
        "Este personaje no conoce el hechizo elegido.",
    ["racial"] = "racial",
    ["No default for this class: choose a spell or an item in the Roles tab."] =
        "Sin valor por defecto para esta clase: elige un hechizo u objeto en la pestaña Roles.",
    ["None of the class spells for this role is learned yet."] =
        "Aún no has aprendido ninguno de los hechizos de la clase para este rol.",

    -- Mouse tab
    ["Left click"] = "Clic izquierdo",
    ["Right click"] = "Clic derecho",
    ["Wheel up"] = "Rueda arriba",
    ["Wheel down"] = "Rueda abajo",
    ["Wheel click"] = "Clic de rueda",
    ["Thumb forward"] = "Pulgar delante",
    ["Thumb back"] = "Pulgar detrás",
    ["Thumb fwd"] = "Pulgar del.",
    -- G HUB's own button names stay as the program shows them.
    ["Mouse Button 5, thumb forward"] = "Mouse Button 5, pulgar delante",
    ["Mouse Button 4, thumb back"] = "Mouse Button 4, pulgar detrás",
    ["G5, far end of the thumb"] = "G5, al fondo del pulgar",
    ["G11, by left click (near)"] = "G11, junto al clic izquierdo (el cercano)",
    ["G10, by left click (far)"] = "G10, junto al clic izquierdo (el lejano)",
    ["G7, wheel tilt left"] = "G7, inclinar rueda a la izquierda",
    ["G8, wheel tilt right"] = "G8, inclinar rueda a la derecha",
    ["G9, behind the wheel (lower)"] = "G9, detrás de la rueda (el de abajo)",
    ["Generic 5-button mouse"] = "Ratón genérico de 5 botones",
    ["Mouse: %s"] = "Ratón: %s",
    ["External setup: none needed for this mouse."] =
        "Configuración externa: este ratón no necesita ninguna.",
    ["Assign in %s:"] = "Asigna en %s:",
    ["the mouse software"] = "el software del ratón",

    -- Roles tab
    ["Now casts:"] = "Ahora lanza:",
    ["Not installed"] = "No instalado",
    ["a rotation helper"] = "un ayudante de rotación",
    ["TiboRoleBind: %s now uses %s too."] = "TiboRoleBind: %s usa ahora también %s.",
    ["TiboRoleBind: %s has nothing for %s and was left as it was."] =
        "TiboRoleBind: %s no tiene nada para %s y se ha dejado como estaba.",
    ["The overlay rings the key %s recommends: blue rotation, red interrupt, green defensive. Needs that addon."] =
        "El visor rodea la tecla que %s recomienda: azul rotación, rojo corte, verde defensiva. Necesita ese addon.",
    ["Level %d: %s"] = "Nivel %d: %s",
    ["Chained spells"] = "Hechizos encadenados",
    ["One key can cast a spell that skips the global cooldown before its own (Judgement before Holy Strike). Off, each of those spells has its own key."] =
        "Una tecla puede lanzar antes del suyo un hechizo que va fuera del cooldown global (Judgement antes de Holy Strike). Apagado, cada uno tiene su tecla.",
    ["Chat messages"] = "Mensajes en el chat",
    ["TiboRoleBind's own notices in the chat: a key that casts another spell, roles without a key, confirmations. Errors always show."] =
        "Los avisos de TiboRoleBind en el chat: una tecla que lanza otro hechizo, roles sin tecla, confirmaciones. Los errores salen siempre.",
    ["Upcoming spells"] = "Próximos hechizos",
    ["The Roles tab says which spell takes a role over next and at what level."] =
        "La pestaña Roles dice qué hechizo ocupará un rol y a qué nivel.",
    ["Your own choice for this character. It replaces the class default, including its per-stance, per-form and stealth spells."] =
        "Elección tuya para este personaje. Sustituye al valor de la clase, incluidos sus hechizos por actitud, forma o sigilo.",
    ["Class default (the first one you know wins; grey = not known):"] =
        "Por defecto en la clase (gana el primero que conozcas; gris = no lo conoces):",
    ["in stealth"] = "en sigilo",
    ["This class has no default for this role."] = "Esta clase no tiene valor por defecto para este rol.",
    ["Use another spell on this character (click one):"] = "Usar otro hechizo en este personaje (pulsa uno):",
    ["Or drop a spell, an item or a mount here."] =
        "O suelta aquí un hechizo, objeto o montura.",
    ["TiboRoleBind: this cannot go on a role (cursor: %s, %s, %s, %s)."] =
        "TiboRoleBind: esto no se puede poner en un rol (cursor: %s, %s, %s, %s).",
    ["Back to class default"] = "Volver al valor de la clase",
    ["Your macro"] = "Tu macro",
    ["Save macro"] = "Guardar macro",
    ["Macro for this role, this character only (yours):"] = "Macro de este rol, solo este personaje (tuya):",
    ["Macro for this role, this character only (written by TiboRoleBind; edit it to make it yours):"] =
        "Macro de este rol, solo este personaje (escrita por TiboRoleBind; edítala para hacerla tuya):",
    ["Your macro replaces everything TiboRoleBind writes for this role. Up to 255 characters."] =
        "Tu macro sustituye todo lo que TiboRoleBind escribe para este rol. Hasta 255 caracteres.",
    ["* = your own choice for this character"] = "* = elección tuya para este personaje",

    -- Share tab
    ["1. Press Export and copy the text with Ctrl+C (Cmd+C on macOS)."] =
        "1. Pulsa Exportar y copia el texto con Ctrl+C (Cmd+C en macOS).",
    ["2. Whoever receives it pastes it here and presses Import. It replaces their whole key layout."] =
        "2. Quien lo reciba lo pega aquí y pulsa Importar. Sustituye toda su distribución de teclas.",
    ["What travels: which role is on each key. What does not: chosen spells, macros, calibration and the overlay look."] =
        "Qué viaja: qué rol hay en cada tecla. Qué no: hechizos elegidos, macros, calibración y aspecto del visor.",
    ["Export"] = "Exportar",
    ["Import"] = "Importar",
    ["TiboRoleBind: imported %d entries."] = "TiboRoleBind: %d entradas importadas.",
    ["TiboRoleBind: import failed, template unchanged: %s."] =
        "TiboRoleBind: la importación ha fallado y la plantilla no cambia: %s.",
    ["Welcome to TiboRoleBind"] = "Bienvenido a TiboRoleBind",
    ["TiboRoleBind now handles a set of your keys by role: interrupt, stun, builder and so on. Your own keybinds are not modified and come back if you turn TiboRoleBind off."] =
        "TiboRoleBind ahora gestiona un conjunto de tus teclas por rol: corte, aturdir, generador y demás. Tus propias teclas no se modifican y vuelven si desactivas TiboRoleBind.",
    ["Pick the keyboard and mouse you have, so the keys match your hardware:"] =
        "Elige el teclado y el ratón que tienes, para que las teclas encajen con tu equipo:",
    ["Wheel up now casts %s and wheel down casts %s. To zoom, hold Shift and turn the wheel."] =
        "La rueda hacia arriba ahora lanza %s y hacia abajo %s. Para el zoom, mantén Shift y gira la rueda.",
    ["The mouse wheel now casts roles. To zoom, hold Shift and turn the wheel."] = "La rueda del ratón ahora lanza roles. Para el zoom, mantén Shift y gira la rueda.",
    ["Keep the wheel for zoom"] = "Dejar la rueda para el zoom",
    ["Those roles then have no key until you assign one in the Mouse tab."] =
        "Esos roles se quedan sin tecla hasta que les asignes una en la pestaña Ratón.",
    ["The wheel zooms again."] = "La rueda vuelve a hacer zoom.",
    ["Done"] = "Hecho",
    ["Open settings"] = "Abrir ajustes",
    ["Type /trb to come back."] = "Escribe /trb para volver aquí.",
    ["Overlay size"] = "Tamaño del visor",
    ["How big the overlay is drawn on screen."] = "Qué tamaño tiene el visor en pantalla.",
    ["Overlay opacity"] = "Opacidad del visor",
    ["How see-through the overlay is. Lower values keep it out of the way."] =
        "Cuánto se transparenta el visor. Con valores bajos estorba menos.",
    ["Only in combat"] = "Solo en combate",
    ["Hides the overlay until a fight starts, and again when it ends."] =
        "Oculta el visor hasta que empieza un combate y lo vuelve a ocultar al terminar.",
    ["Changes for:"] = "Cambios para:",
    ["All characters"] = "Todos los personajes",
    ["This character"] = "Este personaje",
    ["Discard differences (%d)"] = "Descartar diferencias (%d)",
    ["Changed on this character"] = "Cambiada en este personaje",
    ["Changed on this character. Account: %s."] = "Cambiada en este personaje. Cuenta: %s.",
    ["nothing"] = "nada",
    ["Use the account key"] = "Usar la tecla de la cuenta",
    ["In the game: %s (covered while TiboRoleBind uses this key)"] = "En el juego: %s (tapado mientras TiboRoleBind use esta tecla)",
    ["This character keeps its own key here; the change applies to the others."] =
        "Este personaje conserva su propia tecla aquí; el cambio se aplica a los demás.",
    ["Undo last key change"] = "Deshacer último cambio de teclas",
    ["TiboRoleBind: previous layout restored. Press the button again to go back."] =
        "TiboRoleBind: plantilla anterior restaurada. Vuelve a pulsar el botón para deshacerlo.",
    ["You can undo this with Undo, in the Keyboard, Mouse and Share tabs."] =
        "Se puede deshacer con Deshacer, en las pestañas Teclado, Ratón y Compartir.",
    ["This character still has its own key changes on top of it (%d)."] =
        "Este personaje aún tiene cambios propios de teclas encima (%d).",
    ["Export includes this character's own key changes. Import replaces the account layout only."] =
        "Exportar incluye los cambios de teclas propios de este personaje. Importar solo sustituye la plantilla de la cuenta.",
    ["An import can be undone with the button on the right, Undo last key change."] =
        "Una importación se deshace con el botón de la derecha, Deshacer último cambio de teclas.",
    ["TiboRoleBind: this character's key differences were discarded."] =
        "TiboRoleBind: se han descartado las diferencias de teclas de este personaje.",
    ["TiboRoleBind: key template reset to the default."] = "TiboRoleBind: plantilla de teclas restablecida a la predeterminada.",
    ["Talent tree"] = "Árbol de talentos",
    ["Arms"] = "Armas",
    ["Fury"] = "Furia",
    ["Beast Mastery"] = "Dominio de bestias",
    ["Marksmanship"] = "Puntería",
    ["Survival"] = "Supervivencia",
    ["Assassination"] = "Asesinato",
    ["Combat"] = "Combate",
    ["Subtlety"] = "Sutileza",
    ["Discipline"] = "Disciplina",
    ["Shadow"] = "Sombras",
    ["Elemental"] = "Elemental",
    ["Enhancement"] = "Mejora",
    ["Restoration"] = "Restauración",
    ["Affliction"] = "Aflicción",
    ["Demonology"] = "Demonología",
    ["Destruction"] = "Destrucción",
    ["Balance"] = "Equilibrio",
    ["Feral"] = "Feral",
    ["Arcane"] = "Arcano",
    ["Fire"] = "Fuego",
    ["Frost"] = "Escarcha",
    ["Holy"] = "Sagrado",
    ["Protection"] = "Protección",
    ["Retribution"] = "Reprensión",
    ["%s (%s) now casts %s."] = "%s (%s) ahora lanza %s.",
    ["%s (%s) now has no spell."] = "%s (%s) se ha quedado sin hechizo.",
    ["Game keybinds covered by TiboRoleBind"] = "Atajos del juego tapados por TiboRoleBind",
    ["None of the keys TiboRoleBind uses has a game keybind of yours."] = "Ninguna tecla que usa TiboRoleBind tiene un atajo tuyo del juego.",
    ["These do nothing on these keys while TiboRoleBind is on, and come back when it is off."] =
        "No hacen nada en estas teclas mientras TiboRoleBind está encendido, y vuelven al apagarlo.",
    ["%d more not shown."] = "Hay %d más que no caben.",
    ["This character still has wheel keys of its own: change them in the Mouse tab."] =
        "Este personaje conserva teclas propias en la rueda: cámbialas en la pestaña Ratón.",
    ["Calibrating: click a dark key on the drawing, then press that key on your keyboard. Press Finish calibration when you are done."] =
        "Calibrando: pulsa en el dibujo una tecla oscura y luego esa tecla en tu teclado. Pulsa Terminar calibración cuando acabes.",
        ["For keys TiboRoleBind cannot name by itself (Ñ, punctuation, the AZERTY number row): they are drawn dark. Opens the keyboard to teach them. On all your characters."] =
        "Para las teclas que TiboRoleBind no sabe nombrar solo (Ñ, signos, la fila de números en AZERTY): salen oscuras. Abre el teclado para enseñárselas. En todos tus personajes.",
    ["Key calibration"] = "Calibración de teclas",
    ["Finish calibration"] = "Terminar calibración",
    ["Key highlight"] = "Aviso de tecla",
    ["highlight.pixel"] = "Trazos en movimiento",
    ["highlight.glow"] = "Brillo del juego",
    ["highlight.proc"] = "Destello",
    ["highlight.ring"] = "Anillo simple",
    ["The icons that show what each key casts while you play. This character only."] =
        "Los iconos que enseñan qué lanza cada tecla mientras juegas. Solo este personaje.",
    ["Icon spacing"] =
        "Separación de iconos",
    ["The gap between the icons, in pixels."] =
        "El hueco entre iconos, en píxeles.",
    ["Keys without a spell"] =
        "Teclas sin hechizo",
    ["Keys whose role has nothing to cast on this character, drawn as dim empty cells."] =
        "Las teclas cuyo rol no tiene nada que lanzar en este personaje, dibujadas como casillas vacías y tenues.",
    ["\"TiboRoleBind\" label"] =
        "Etiqueta \"TiboRoleBind\"",
    ["The small text above the overlay. Hidden, you can still drag the overlay from that spot."] =
        "El texto pequeño sobre el visor. Oculto, se sigue pudiendo arrastrar el visor desde ese sitio.",
    ["Key names"] =
        "Nombres de tecla",
    ["The name of the key in the corner of each icon."] =
        "El nombre de la tecla en la esquina de cada icono.",
    ["Key name size"] =
        "Tamaño del nombre",
    ["How big the key names are written."] =
        "A qué tamaño se escriben los nombres de tecla.",
    ["Press flash"] =
        "Destello al pulsar",
    ["A gold border for a moment on the key you press."] =
        "Un borde dorado durante un instante en la tecla que pulsas.",
    ["Cooldown numbers"] =
        "Números de reutilización",
    ["The seconds left, written over the cooldown sweep by the game."] =
        "Los segundos que faltan, que el juego escribe sobre el barrido de reutilización.",
    ["Out-of-range tint"] =
        "Tinte fuera de alcance",
    ["Icons turn red when the spell cannot reach your target."] =
        "Los iconos se tiñen de rojo cuando el hechizo no alcanza a tu objetivo.",
    ["Overlay"] =
        "Visor",
    ["Icons"] =
        "Iconos",
    ["Visuals"] =
        "Aspecto",
    ["How the overlay marks the key to press, and its three colours. Dashes, glow and burst need %s, which rotation helpers usually bring."] =
        "Cómo marca el visor la tecla que toca pulsar, y sus tres colores. Trazos, brillo y destello necesitan %s, que suelen traer los ayudantes de rotación.",
    ["Highlight offset"] =
        "Separación del aviso",
    ["How far outside the icon the highlight runs. Raise it if the glow sits over the icon."] =
        "A qué distancia por fuera del icono va el aviso. Súbelo si el brillo queda encima del icono.",
    ["Rotation colour"] =
        "Color de la rotación",
    ["Defensive colour"] =
        "Color de la defensiva",
    ["Interrupt colour"] =
        "Color del corte",
    ["Flash colour"] =
        "Color del destello",
    ["Click: choose a colour. Right-click: the default colour."] =
        "Clic: elegir un color. Clic derecho: el color por defecto.",
    -- Titles of the General tab's cards and the help panel of the settings tabs.
    ["Keys"] = "Teclas",
    ["Addon"] = "Addon",
    ["Own settings"] = "Ajustes propios",
    ["Lit: this character's own copy of the group, started from the account's. Keys: the rows of Keys above Second layer. Overlay: the looks in the Visuals tab. Addon: the first four rows of Addon. Unlit: the account's."] =
        "Encendido: copia propia de este personaje, que parte de la de la cuenta. Teclas: las filas de Teclas sobre Segunda capa. Visor: el aspecto de la pestaña Aspecto. Addon: las cuatro primeras filas de Addon. Apagado: la de la cuenta.",
    ["Point at a setting to read what it does."] = "Pasa el ratón por un ajuste para leer qué hace.",
    -- /trb's list of commands (Core.lua)
    ["|cff66ccffTiboRoleBind|r commands:"] =
        "|cff66ccffTiboRoleBind|r, comandos:",
    ["opens or closes the window (/tiborolebind works too)"] =
        "abre o cierra la ventana (también vale /tiborolebind)",
    ["lists your keys and what each one casts"] =
        "lista tus teclas y lo que lanza cada una",
    ["shows the welcome panel again"] =
        "muestra otra vez el panel de bienvenida",
    ["applies the keys again"] =
        "aplica de nuevo las teclas",
    ["turns TiboRoleBind's keys on for this character"] =
        "activa las teclas de TiboRoleBind en este personaje",
    ["gives this character's keys back to your own keybinds"] =
        "devuelve las teclas de este personaje a tus propios atajos",
    ["puts a spell or an item on a role for this character; none goes back to the class default"] =
        "pone un hechizo o un objeto en un rol para este personaje; none vuelve al valor de la clase",
    ["picks your mouse; without one, lists the mice"] =
        "elige tu ratón; sin nombre, lista los ratones",
    ["says which mouse buttons to assign in the mouse's own software"] =
        "dice qué botones del ratón asignar en el programa del propio ratón",
    ["shows or hides the overlay"] =
        "muestra u oculta el visor",
    ["swaps the keyboard and mouse halves of the overlay"] =
        "intercambia las mitades de teclado y de ratón del visor",
    ["shows or hides the minimap button"] =
        "muestra u oculta el botón del minimapa",
    ["shows what the game answers TiboRoleBind, to copy into a bug report"] =
        "muestra lo que el juego responde a TiboRoleBind, para copiarlo en un informe de error",
    ["prints the state of the keys and this session's internal errors"] =
        "escribe el estado de las teclas y los errores internos de esta sesión",
    ["records the rotation helper's recommendations and your casts on this character, or stops and erases them"] =
        "graba las recomendaciones del ayudante de rotación y tus lanzamientos en este personaje, o deja de grabar y los borra",

    -- UI/Tour.lua
    ["Your keys, by role"] = "Tus teclas, por rol",
    ["Each key has a role, not a spell: the interrupt key is Kick on a rogue and Counterspell on a mage. Learn your keys once, for every character."] =
        "Cada tecla tiene un rol, no un hechizo: la de cortar es Kick en un pícaro y Counterspell en un mago. Te aprendes las teclas una vez, para todos tus personajes.",
    ["click a key."] = "haz clic en una tecla.",
    ["The key you picked"] = "La tecla que has elegido",
    ["Here you see its role and what it casts now. Drop a spell or an item from your bags on a key and it casts that, on this character only."] =
        "Aquí ves su rol y lo que lanza ahora. Suelta un hechizo o un objeto de tus bolsas en una tecla y lanzará eso, solo en este personaje.",
    ["Give it a role"] = "Dale un rol",
    ["With a key selected, click one of these and the key has that role. The free slots at the end are for whatever you like."] =
        "Con una tecla seleccionada, haz clic en uno de estos y la tecla pasa a tener ese rol. Los huecos libres del final son para lo que quieras.",
    ["For all, or only this one"] = "Para todos o solo este",
    ["All characters changes the key everywhere. This character changes it only here, and the others keep theirs."] =
        "Todos los personajes cambia la tecla en todos. Este personaje la cambia solo aquí, y los demás conservan la suya.",
    ["Made a mistake?"] = "¿Te has equivocado?",
    ["Undo takes back the last key change. Try things without fear: your own keybinds in the game are never touched."] =
        "Deshacer revierte el último cambio de teclas. Prueba sin miedo: tus atajos del juego no se tocan nunca.",
    ["More with Shift, Ctrl and Alt"] = "Más con Mayús, Ctrl y Alt",
    ["The same key can have another role with each of them. The number says how many keys it already has."] =
        "La misma tecla puede tener otro rol con cada una. El número dice cuántas teclas tiene ya.",
    ["pick another one here."] = "elige aquí otra.",
    ["Your mouse"] = "Tu ratón",
    ["Its buttons and the wheel work like keys. As it comes, the wheel interrupts and stuns, and Shift + wheel zooms. Choose your mouse model on the right."] =
        "Sus botones y la rueda funcionan como teclas. De inicio, la rueda corta y aturde, y Mayús + rueda acerca la cámara. A la derecha eliges el modelo de tu ratón.",
    ["What each role casts"] = "Qué lanza cada rol",
    ["Every role, with its key and the spell this character has for it."] =
        "Todos los roles, con su tecla y el hechizo que este personaje tiene para cada uno.",
    ["click another role."] = "haz clic en otro rol.",
    ["Change what it casts"] = "Cambia lo que lanza",
    ["Click another spell, drop an item, or write your own macro. Potion and mount start empty: drop yours here."] =
        "Haz clic en otro hechizo, suelta un objeto o escribe tu propia macro. Poción y montura empiezan vacíos: suelta aquí los tuyos.",
    ["Your keys on screen"] = "Tus teclas en pantalla",
    ["The overlay shows what each key would cast right now, with its cooldown: a help until you know them by heart. Here you change its size, its opacity and what it shows, or hide it."] =
        "El visor en pantalla enseña lo que lanzaría cada tecla ahora mismo, con su reutilización: una ayuda hasta que te las sepas. Aquí cambias su tamaño, su opacidad y lo que muestra, o lo ocultas.",
    ["Share your keys"] = "Comparte tus teclas",
    ["Your whole layout in one line of text: Export it to keep a copy or give it to a friend, and Import loads one."] =
        "Todas tus teclas en una línea de texto: Exportar te la da para guardarla o pasársela a alguien, e Importar carga una.",
    ["Everything else"] = "Lo demás",
    ["Dark keys on the drawing? Calibrate them here. At the bottom, which of your own game keybinds wait under these keys. Look has this tour again."] =
        "¿Teclas oscuras en el dibujo? Aquí las calibras. Abajo, cuáles de tus atajos del juego quedan debajo de estas teclas. En Aspecto está esta visita otra vez.",
    ["On or off"] = "Activar o desactivar",
    ["Off gives every key back to your own keybinds at once. In combat nothing changes: it waits until the fight ends."] =
        "Desactivado, todas las teclas vuelven al momento a tus atajos. En combate no cambia nada: espera a que termine.",
}
