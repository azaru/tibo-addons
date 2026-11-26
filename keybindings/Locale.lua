-- Window texts: English by default, Spanish on esES / esMX clients.
-- License: GPL-3.0-or-later.
local _, ns = ...

-- Missing keys fall back to the key itself, so plain English sentences are
-- their own keys. Role names and descriptions use "role.<id>" / "desc.<id>".
local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

-- Role names are printed on 58px keycaps: keep every word at 9 letters or
-- fewer so it wraps instead of being cut.
local EN = {
    ["role.interrupt"] = "Interrupt",
    ["role.stun_main"] = "Stun",
    ["role.cc_quick"] = "Quick CC",
    ["role.defensive_major"] = "Major defensive",
    ["role.panic"] = "Panic",
    ["role.mobility"] = "Mobility",
    ["role.cc_long"] = "Long CC",
    ["role.defensive_minor"] = "Minor defensive",
    ["role.potion"] = "Potion",
    ["role.builder"] = "Builder",
    ["role.finisher"] = "Finisher",
    ["role.maintain_buff"] = "Buff",
    ["role.dot"] = "DoT",
    ["role.opener"] = "Opener",
    ["role.aoe"] = "AoE",
    ["role.cd_offensive"] = "Offensive CD",
    ["role.utility"] = "Utility",
    ["role.self_heal_ooc"] = "Self-heal",
    ["role.mount"] = "Mount",
    ["role.extra_1"] = "Extra 1",
    ["role.extra_2"] = "Extra 2",
    ["role.extra_3"] = "Extra 3",
    ["role.extra_4"] = "Extra 4",
    ["role.extra_5"] = "Extra 5",
    ["role.extra_6"] = "Extra 6",

    ["desc.interrupt"] = "Stops the enemy's cast.",
    ["desc.stun_main"] = "Your main stun.",
    ["desc.cc_quick"] = "Instant, short crowd control.",
    ["desc.defensive_major"] = "Big defensive on a long cooldown.",
    ["desc.panic"] = "Emergency button.",
    ["desc.mobility"] = "Speed, or getting to the target.",
    ["desc.cc_long"] = "Long crowd control.",
    ["desc.defensive_minor"] = "Small, frequent defensive.",
    ["desc.potion"] = "A potion or another item: choose it in the Roles tab.",
    ["desc.builder"] = "Main attack, the one you press the most.",
    ["desc.finisher"] = "Spends resources or hits hard.",
    ["desc.maintain_buff"] = "Buff you keep active.",
    ["desc.dot"] = "Damage over time.",
    ["desc.opener"] = "What you start a fight with.",
    ["desc.aoe"] = "Area damage.",
    ["desc.cd_offensive"] = "Offensive cooldown.",
    ["desc.utility"] = "Class utility.",
    ["desc.self_heal_ooc"] = "Healing between fights.",
    ["desc.mount"] = "Your mount: choose the item in the Roles tab.",
    ["desc.extra_1"] = "Free slot: any spell, item or macro you choose in the Roles tab.",
    ["desc.extra_2"] = "Free slot: any spell, item or macro you choose in the Roles tab.",
    ["desc.extra_3"] = "Free slot: any spell, item or macro you choose in the Roles tab.",
    ["desc.extra_4"] = "Free slot: any spell, item or macro you choose in the Roles tab.",
    ["desc.extra_5"] = "Free slot: any spell, item or macro you choose in the Roles tab.",
    ["desc.extra_6"] = "Free slot: any spell, item or macro you choose in the Roles tab.",

    ["gear.dagger"] = "Dagger in main hand",
    ["gear.shield"] = "Shield equipped",

    ["target.default"] = "default",
    ["target.player"] = "self",
    ["target.focus"] = "focus",
}

local ES = {
    ["role.interrupt"] = "Corte",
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
    ["Right-click: overlay on or off"] = "Clic derecho: mostrar u ocultar el visor",
    ["Drag: move around the minimap"] = "Arrastrar: mover alrededor del minimapa",
    ["Layer:"] = "Capa:",
    ["Rotation"] = "Rotación",
    ["Reaction"] = "Reacción",
    ["Defense and utility"] = "Defensa y utilidad",
    ["Free slots"] = "Huecos libres",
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
    ["Calibrating..."] = "Calibrando...",
    ["Click a key on the diagram, then press that key on your keyboard."] =
        "Pulsa una tecla del esquema y después esa tecla en tu teclado.",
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
    ["Button behind the wheel"] = "Botón de detrás de la rueda",
    ["Behind wheel"] = "Tras la rueda",
    ["Generic 5-button mouse"] = "Ratón genérico de 5 botones",
    ["Mouse: %s"] = "Ratón: %s",
    ["External setup: none needed for this mouse."] =
        "Configuración externa: este ratón no necesita ninguna.",
    ["Assign in %s:"] = "Asigna en %s:",
    ["the mouse software"] = "el software del ratón",

    -- Roles tab
    ["Now casts:"] = "Ahora lanza:",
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
}

local locale = GetLocale()
for key, text in pairs(EN) do
    L[key] = text
end
if locale == "esES" or locale == "esMX" then
    for key, text in pairs(ES) do
        L[key] = text
    end
end
