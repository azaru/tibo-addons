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
    ["desc.mount"] = "Tu montura: elige el objeto en la pestaña Roles.",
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

    -- Tabs and shared controls
    ["Keyboard"] = "Teclado",
    ["Mouse"] = "Ratón",
    ["Roles"] = "Roles",
    ["Share"] = "Compartir",
    ["General"] = "General",
    ["In combat: key changes apply when combat ends."] = "En combate: los cambios de teclas se aplican al salir del combate.",
    ["RoleBind: waiting for combat to end"] = "RoleBind: esperando a salir de combate",
    ["This character"] = "Este personaje",
    ["Whole account"] = "Toda la cuenta",
    ["Keybinds"] = "Teclas",
    ["RoleBind's keys work on this character. Off gives every key back to your own bindings."] =
        "Las teclas de RoleBind funcionan en este personaje. Apagado devuelve cada tecla a tus propios atajos.",
    ["On-screen overlay"] = "Visor en pantalla",
    ["The icons that show what each key casts while you play."] =
        "Los iconos que enseñan qué lanza cada tecla mientras juegas.",
    ["Overlay position"] = "Posición del visor",
    ["Puts the overlay back under the middle of the screen. You move it by dragging its \"RoleBind\" label."] =
        "Devuelve el visor a debajo del centro de la pantalla. Se mueve arrastrando su etiqueta \"RoleBind\".",
    ["Overlay order"] = "Orden del visor",
    ["Which group is drawn on the left. Mouse first suits a left-handed mouse."] =
        "Qué grupo se dibuja a la izquierda. El ratón primero va mejor para zurdos.",
    ["Second layer"] = "Segunda capa",
    ["The modifier of the second set of keys (free slots 7 to 15 and the mount). Changing it moves those keys to the new one."] =
        "El modificador del segundo juego de teclas (huecos libres 7 a 15 y la montura). Al cambiarlo, esas teclas pasan al nuevo.",
    ["Modifier keys"] = "Teclas modificadoras",
    ["Which modifiers get a small cell on the overlay. A cell lights up while you hold the key and when the recommended spell needs it."] =
        "Qué modificadores tienen una casilla pequeña en el visor. La casilla se enciende mientras mantienes la tecla y cuando el hechizo recomendado la necesita.",
    ["Movement keys"] = "Teclas de movimiento",
    ["Draws your movement keys on the overlay as dim empty cells, so you can see where your hand rests."] =
        "Dibuja tus teclas de movimiento en el visor como casillas vacías y tenues, para ver dónde descansa la mano.",
    ["Cursor first"] = "Cursor primero",
    ["Interrupts, long control and friendly spells go to the unit under the cursor when there is one, and to your target otherwise."] =
        "Cortes, control largo y hechizos amistosos van a la unidad bajo el cursor cuando la hay, y si no a tu objetivo.",
    ["Mouse wheel"] = "Rueda del ratón",
    ["Inverted swaps wheel up and wheel down, for systems that scroll the other way round (macOS natural scrolling)."] =
        "Invertida intercambia rueda arriba y rueda abajo, para sistemas que desplazan al revés (desplazamiento natural de macOS).",
    ["Normal"] = "Normal",
    ["Inverted"] = "Invertida",
    ["Minimap button"] = "Botón del minimapa",
    ["Left-click opens this window; right-click shows or hides the overlay."] =
        "Clic izquierdo abre esta ventana; clic derecho muestra u oculta el visor.",
    ["Key template"] = "Plantilla de teclas",
    ["Puts every role back on its default key, for all characters. Your own layout is lost."] =
        "Devuelve cada rol a su tecla por defecto, en todos los personajes. Se pierde tu distribución.",
    ["On"] = "Encendido",
    ["Off"] = "Apagado",
    ["Shown"] = "Visible",
    ["Hidden"] = "Oculto",
    ["Reset position"] = "Recolocar",
    ["Mouse, keyboard"] = "Ratón, teclado",
    ["Keyboard, mouse"] = "Teclado, ratón",
    ["Reset to default"] = "Restablecer",
    ["Click again to confirm"] = "Pulsa otra vez para confirmar",
    ["Left-click: settings"] = "Clic izquierdo: configuración",
    ["RoleBind check"] = "Comprobación de RoleBind",
    ["Open or close RoleBind"] = "Abrir o cerrar RoleBind",
    ["Click the text, then Ctrl+A and Ctrl+C (Cmd on macOS) to copy it all."] =
        "Pulsa en el texto y luego Ctrl+A y Ctrl+C (Cmd en macOS) para copiarlo entero.",
    ["RoleBind: run the check out of combat."] = "RoleBind: lanza la comprobación fuera de combate.",
    ["RoleBind has its own window. Type /rolebind or use the button below."] =
        "RoleBind tiene su propia ventana. Escribe /rolebind o usa el botón de abajo.",
    ["Right-click: overlay on or off"] = "Clic derecho: mostrar u ocultar el visor",
    ["Drag: move around the minimap"] = "Arrastrar: mover alrededor del minimapa",
    ["Role on another layer"] = "Con rol en otra capa",
    ["Undo"] = "Deshacer",
    ["Also on: %s"] = "También en: %s",
    ["Now casts: %s"] = "Ahora lanza: %s",
    ["RoleBind: the second layer is now on %s."] = "RoleBind: la segunda capa está ahora en %s.",
    ["Layer:"] = "Capa:",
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
    ["Select a key, then choose its role below. With none selected, a role shows where it is."] =
        "Selecciona una tecla y elige su rol abajo. Sin ninguna seleccionada, un rol enseña dónde está.",
    ["None"] = "Ninguna",
    ["Target: %s"] = "Objetivo: %s",
    ["Calibrate keys"] = "Calibrar teclas",
    ["Keyboard: %s"] = "Teclado: %s",
    ["English US (ANSI)"] = "Inglés EE. UU. (ANSI)",
    ["English UK (ISO)"] = "Inglés Reino Unido (ISO)",
    ["French (AZERTY)"] = "Francés (AZERTY)",
    ["German (QWERTZ)"] = "Alemán (QWERTZ)",
    ["Press the physical key labelled  %s  (Esc cancels)."] =
        "Pulsa la tecla física marcada como  %s  (Esc cancela).",
    ["RoleBind: calibration is not available in combat."] =
        "RoleBind: no se puede calibrar en combate.",

    -- Legend and tooltips
    ["Assigned"] = "Asignada",
    ["Role without a spell"] = "Rol sin hechizo",
    ["Free"] = "Libre",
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
    ["RoleBind: Hekili Forever now uses %s too."] = "RoleBind: Hekili Forever usa ahora también %s.",
    ["RoleBind: Hekili Forever has nothing for %s and was left as it was."] =
        "RoleBind: Hekili Forever no tiene nada para %s y se ha dejado como estaba.",
    ["The overlay rings the key Hekili Forever recommends: blue rotation, red interrupt, green defensive. Needs that addon."] =
        "El visor rodea la tecla que Hekili Forever recomienda: azul rotación, rojo corte, verde defensiva. Necesita ese addon.",
    ["Level %d: %s"] = "Nivel %d: %s",
    ["Chained spells"] = "Hechizos encadenados",
    ["One key can cast a spell that skips the global cooldown before its own (Judgement before Holy Strike). Off, each of those spells has its own key."] =
        "Una tecla puede lanzar antes del suyo un hechizo que va fuera del cooldown global (Judgement antes de Holy Strike). Apagado, cada uno tiene su tecla.",
    ["Upcoming spells"] = "Próximos hechizos",
    ["The Roles tab says which spell takes a role over next and at what level."] =
        "La pestaña Roles dice qué hechizo ocupará un rol y a qué nivel.",
    ["Your own choice for this character. It replaces the class default, including its per-stance, per-form and stealth spells."] =
        "Elección tuya para este personaje. Sustituye al valor de la clase, incluidos sus hechizos por actitud, forma o sigilo.",
    ["Class default (the first one you know wins; grey = not known):"] =
        "Por defecto en la clase (gana el primero que conozcas; gris = no lo conoces):",
    ["in stealth"] = "en sigilo",
    ["This class has no default for this role."] = "Esta clase no tiene valor por defecto para este rol.",
    ["Use another spell (click one):"] = "Usar otro hechizo (pulsa uno):",
    ["Or drop a spell or an item here."] =
        "O suelta aquí un hechizo u objeto.",
    ["Back to class default"] = "Volver al valor de la clase",
    ["Your macro"] = "Tu macro",
    ["Save macro"] = "Guardar macro",
    ["Macro for this key (yours):"] = "Macro de esta tecla (tuya):",
    ["Macro for this key (written by RoleBind; edit it to make it yours):"] =
        "Macro de esta tecla (escrita por RoleBind; edítala para hacerla tuya):",
    ["Your macro replaces everything RoleBind writes for this role. Up to 255 characters."] =
        "Tu macro sustituye todo lo que RoleBind escribe para este rol. Hasta 255 caracteres.",
    ["* = your own choice for this character"] = "* = elección tuya para este personaje",

    -- Share tab
    ["Export writes the whole template as one line: copy it with Ctrl+C (Cmd+C on macOS)."] =
        "Exportar escribe toda la plantilla en una línea: cópiala con Ctrl+C (Cmd+C en macOS).",
    ["To import, paste a line here and press Import. It replaces the whole template."] =
        "Para importar, pega una línea aquí y pulsa Importar. Sustituye toda la plantilla.",
    ["Only the template travels: calibration and character choices do not."] =
        "Solo viaja la plantilla: la calibración y las elecciones del personaje no.",
    ["Export"] = "Exportar",
    ["Import"] = "Importar",
    ["RoleBind: imported %d entries."] = "RoleBind: %d entradas importadas.",
    ["RoleBind: import failed, template unchanged: %s."] =
        "RoleBind: la importación ha fallado y la plantilla no cambia: %s.",
    ["Welcome to RoleBind"] = "Bienvenido a RoleBind",
    ["RoleBind now handles a set of your keys by role: interrupt, stun, builder and so on. Your own keybinds are not modified and come back if you turn RoleBind off."] =
        "RoleBind ahora gestiona un conjunto de tus teclas por rol: corte, aturdir, generador y demás. Tus propias teclas no se modifican y vuelven si desactivas RoleBind.",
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
    ["Close"] = "Cerrar",
    ["Open settings"] = "Abrir ajustes",
    ["Type /rolebind to come back."] = "Escribe /rolebind para volver aquí.",
    ["Overlay size"] = "Tamaño del visor",
    ["How big the overlay is drawn on screen."] = "Qué tamaño tiene el visor en pantalla.",
    ["Overlay opacity"] = "Opacidad del visor",
    ["How see-through the overlay is. Lower values keep it out of the way."] =
        "Cuánto se transparenta el visor. Con valores bajos estorba menos.",
    ["Only in combat"] = "Solo en combate",
    ["Hides the overlay until a fight starts, and again when it ends."] =
        "Oculta el visor hasta que empieza un combate y lo vuelve a ocultar al terminar.",
    ["Editing: all characters"] = "Editando: todos los personajes",
    ["Editing: this character"] = "Editando: este personaje",
    ["Discard differences (%d)"] = "Descartar diferencias (%d)",
    ["Changed on this character"] = "Cambiada en este personaje",
    ["Changed on this character. Account: %s."] = "Cambiada en este personaje. Cuenta: %s.",
    ["nothing"] = "nada",
    ["Use the account key"] = "Usar la tecla de la cuenta",
    ["In the game: %s"] = "En el juego: %s",
    ["This character keeps its own key here; the change applies to the others."] =
        "Este personaje conserva su propia tecla aquí; el cambio se aplica a los demás.",
    ["Restore previous layout"] = "Restaurar plantilla anterior",
    ["RoleBind: previous layout restored. Press the button again to go back."] =
        "RoleBind: plantilla anterior restaurada. Vuelve a pulsar el botón para deshacerlo.",
    ["You can undo this in the Share tab (Restore previous layout)."] =
        "Puedes deshacerlo en la pestaña Compartir (Restaurar plantilla anterior).",
    ["This character still has its own key changes on top of it (%d)."] =
        "Este personaje aún tiene cambios propios de teclas encima (%d).",
    ["Export includes this character's own key changes. Import replaces the account layout only."] =
        "Exportar incluye los cambios de teclas propios de este personaje. Importar solo sustituye la plantilla de la cuenta.",
    ["Import, reset to default and discarding differences can be undone with Restore previous layout."] =
        "Importar, restablecer la plantilla y descartar diferencias se pueden deshacer con Restaurar plantilla anterior.",
    ["RoleBind: this character's key differences were discarded."] =
        "RoleBind: se han descartado las diferencias de teclas de este personaje.",
    ["RoleBind: key template reset to the default."] = "RoleBind: plantilla de teclas restablecida a la predeterminada.",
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
    ["Game keybinds covered by RoleBind"] = "Atajos del juego tapados por RoleBind",
    ["None of the keys RoleBind uses has a game keybind of yours."] = "Ninguna tecla que usa RoleBind tiene un atajo tuyo del juego.",
    ["These do nothing on these keys while RoleBind is on, and come back when it is off."] =
        "No hacen nada en estas teclas mientras RoleBind está encendido, y vuelven al apagarlo.",
    ["%d more not shown."] = "Hay %d más que no caben.",
    ["This character still has wheel keys of its own: change them in the Mouse tab."] =
        "Este personaje conserva teclas propias en la rueda: cámbialas en la pestaña Ratón.",
    ["Calibrating: click a dark key on the drawing, then press that key on your keyboard. Press Finish calibration when you are done."] =
        "Calibrando: pulsa en el dibujo una tecla oscura y luego esa tecla en tu teclado. Pulsa Terminar calibración cuando acabes.",
    ["For keys RoleBind cannot name by itself (Ñ, punctuation, the AZERTY number row): they are drawn dark. Opens the keyboard to teach them."] =
        "Para las teclas que RoleBind no sabe nombrar solo (Ñ, signos, la fila de números en AZERTY): salen oscuras. Abre el teclado para enseñárselas.",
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
    ["\"RoleBind\" label"] =
        "Etiqueta \"RoleBind\"",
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
    ["How the overlay marks the key to press, and its three colours. Dashes, glow and burst need LibCustomGlow, which Hekili Forever brings."] =
        "Cómo marca el visor la tecla que toca pulsar, y sus tres colores. Trazos, brillo y destello necesitan LibCustomGlow, que trae Hekili Forever.",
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
}
