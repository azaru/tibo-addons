-- TiboQoL's texts: English as written in the code, Spanish for esES and esMX.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

local locale = GetLocale()
if locale == "esES" or locale == "esMX" then
    L["Quality of life"] = "Comodidad"
    L["General"] = "General"
    L["Minimap button"] = "Botón del minimapa"
    L["A button on the minimap's edge that opens this window. Drag it to move it."] =
        "Un botón en el borde del minimapa que abre esta ventana. Arrástralo para moverlo."
    L["Click: settings"] = "Clic: ajustes"
    L["Settings"] = "Ajustes"
    L["Minimap button and look"] = "Botón del minimapa y aspecto"
    L["What is not a module: the minimap button, and the size and look of every Tibo window."] =
        "Lo que no es un módulo: el botón del minimapa, y el tamaño y el aspecto de todas las ventanas Tibo."
    L["Turns it on or off; its settings are kept while it is off."] =
        "Lo activa o lo desactiva; sus ajustes se guardan mientras está desactivado."
    L["Opens TiboQoL's settings"] = "Abre los ajustes de TiboQoL"
    L["TiboQoL has its own window. Type /tibo qol or use the button below."] =
        "TiboQoL tiene su propia ventana. Escribe /tibo qol o usa el botón de abajo."
    L["Open settings"] = "Abrir ajustes"
    L["Flight bar"] = "Barra de vuelo"
    L["While you fly from a flight master, a bar shows where to and the time left."] =
        "Mientras vuelas desde un maestro de vuelo, una barra muestra el destino y el tiempo que queda."
    L["Time left on a flight"] = "Tiempo que queda de vuelo"
    L["%s flown"] = "%s de vuelo"
    L["Drag the bar"] = "Arrastra la barra"
    L["Place the bar"] = "Colocar la barra"
    L["Shows the bar, with a sample flight when you are not flying, to drag where you want it. Click again when it is in place."] =
        "Muestra la barra, con un vuelo de ejemplo si no estás volando, para arrastrarla adonde quieras. Vuelve a hacer clic cuando esté en su sitio."
    L["Move"] = "Mover"
    L["Done"] = "Hecho"
    L["PvP alert"] = "Aviso JcJ"
    L["Warns you when an enemy player comes near: a sound, a big message and a list of the enemies seen lately. Off in dungeons, raids and battlegrounds."] =
        "Te avisa cuando se acerca un jugador enemigo: un sonido, un mensaje grande y una lista de los enemigos vistos hace poco. Desactivado en mazmorras, bandas y campos de batalla."
    L["Enemy players nearby"] = "Jugadores enemigos cerca"
    L["Enemies seen"] = "Enemigos vistos"
    L["%d s"] = "%d s"
    L["%d min"] = "%d min"
    L["Enemy nameplates"] = "Placas de enemigos"
    L["Enemy players are seen by their nameplates, up to about 40 yards away: turn on the game's enemy nameplates (and to see them out of combat, always show nameplates). Without them only your target, mouseover and focus are seen. This is the game's setting, not changed here."] =
        "Los jugadores enemigos se ven por sus placas de nombre, hasta unas 40 yardas: activa las placas de enemigos del juego (y, para verlos fuera de combate, mostrar siempre las placas). Sin ellas solo se ven tu objetivo, el que señala el ratón y tu foco. Es un ajuste del juego, no se cambia aquí."
    L["off in the game's settings"] = "desactivadas en los ajustes del juego"
    L["on"] = "activadas"
    L["unknown"] = "desconocido"
    L["Only if attackable"] = "Solo si es atacable"
    L["Alerts only for enemies you can attack now, flagged for PvP when the game says so."] =
        "Avisa solo de los enemigos que puedes atacar ahora, marcados para JcJ cuando el juego lo dice."
    L["Ignore levels below"] = "Ignorar niveles por debajo"
    L["Ignores enemies more than this many levels below you; 0 ignores none. An enemy whose level shows as a skull is never ignored."] =
        "Ignora a los enemigos que estén más de estos niveles por debajo de ti; 0 no ignora a ninguno. Un enemigo cuyo nivel se ve como una calavera nunca se ignora."
    L["Same player again after, min"] = "Mismo jugador de nuevo tras, min"
    L["A player already alerted is alerted again only once unseen for this many minutes, from 1 to 60. Each player has their own count, started over each time they are seen."] =
        "De un jugador ya avisado se avisa de nuevo solo cuando lleva estos minutos sin verse, de 1 a 60. Cada jugador lleva su propia cuenta, que empieza de nuevo cada vez que se le ve."
    L["Sound"] = "Sonido"
    L["The sound an alert plays; choosing one plays it. None: no sound."] =
        "El sonido que reproduce un aviso; al elegir uno, se reproduce. Ninguno: sin sonido."
    L["Raid warning"] = "Aviso de banda"
    L["Alarm clock"] = "Despertador"
    L["GM message"] = "Mensaje de MJ"
    L["Map ping"] = "Señal en el mapa"
    L["Invitation"] = "Invitación"
    L["None"] = "Ninguno"
    L["Big message"] = "Mensaje grande"
    L["Shows a line in the middle of the screen with the enemy's name, class and level."] =
        "Muestra una línea en el centro de la pantalla con el nombre, la clase y el nivel del enemigo."
    L["Messages at once"] = "Mensajes a la vez"
    L["How many big messages show at once, from 1 to 5: the newest on top, each fading on its own; with all of them showing, a new one takes the oldest's place."] =
        "Cuántos mensajes grandes se muestran a la vez, de 1 a 5: el más reciente arriba, y cada uno se desvanece por su cuenta; si se muestran todos, uno nuevo ocupa el lugar del más antiguo."
    L["Place the messages"] = "Colocar los mensajes"
    L["Shows sample messages where the big messages appear, to drag where you want them. Click again when they are in place."] =
        "Muestra mensajes de ejemplo donde aparecen los mensajes grandes, para arrastrarlos adonde quieras. Vuelve a hacer clic cuando estén en su sitio."
    L["Size of the messages, %"] = "Tamaño de los mensajes, %"
    L["How big the big messages are drawn, from 50 to 200; they stay where you placed them."] =
        "El tamaño con que se dibujan los mensajes grandes, de 50 a 200; se quedan donde los colocaste."
    L["List of enemies"] = "Lista de enemigos"
    L["Shows a small list of the enemies seen lately, the latest seen first; drag it to move it, close it with its X."] =
        "Muestra una pequeña lista de los enemigos vistos hace poco, los últimos vistos primero; arrástrala para moverla y ciérrala con su X."
    L["Enemies listed, at most"] = "Enemigos en la lista, como máximo"
    L["How many enemies the list shows at most, from 1 to 20."] =
        "Cuántos enemigos muestra la lista como máximo, de 1 a 20."
    L["Listed for, min"] = "En la lista durante, min"
    L["How long an enemy stays on the list once unseen, from 1 to 60 minutes."] =
        "Cuánto tiempo sigue un enemigo en la lista desde que dejó de verse, de 1 a 60 minutos."
end
