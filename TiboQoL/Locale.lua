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
    L["Disenchant button"] = "Botón de desencantar"
    L["One click per item"] = "Un clic por objeto"
    L["A button that disenchants the copies of one item in your bags, one click each. Drop an item on it to choose it, right-click it to forget it, Shift-drag it to move it. Shown only to a character who knows Disenchant."] =
        "Un botón que desencanta las copias de un objeto de tus bolsas, un clic cada una. Suelta un objeto en él para elegirlo, haz clic derecho para olvidarlo y arrástralo con Mayús para moverlo. Solo lo ve un personaje que sabe Desencantar."
    L["Item %d"] = "Objeto %d"
    L["%d left in your bags."] = "Quedan %d en tus bolsas."
    L["No item chosen."] = "Ningún objeto elegido."
    L["Drop an item on the button to choose it. Left-click: disenchant the next one. Right-click: forget it. Shift-drag: move the button."] =
        "Suelta un objeto en el botón para elegirlo. Clic izquierdo: desencanta el siguiente. Clic derecho: olvídalo. Arrastrar con Mayús: mueve el botón."
    L["Key"] = "Tecla"
    L["The key that disenchants the next one, as a left click on the button does. Click, then press the key, with Shift, Ctrl or Alt if you like; Esc cancels. While the button shows it takes the place of what the game binds to that key."] =
        "La tecla que desencanta el siguiente, como un clic izquierdo en el botón. Haz clic y pulsa la tecla, con Mayús, Ctrl o Alt si quieres; Esc cancela. Mientras se ve el botón, sustituye a lo que el juego asigna a esa tecla."
    L["Press a key..."] = "Pulsa una tecla..."
    L["No key"] = "Sin tecla"
    L["Remove the key"] = "Quitar la tecla"
    L["The key goes back to what the game binds it to."] = "La tecla vuelve a hacer lo que el juego le asigna."
    L["Remove"] = "Quitar"
    L["Fast loot"] = "Botín rápido"
    L["Loot taken at once"] = "El botín, de una vez"
    L["With the game's auto loot on, takes everything as the loot window opens, without waiting for it to draw each item. The auto loot key (Shift at first) switches it as it does auto loot. Turn off any other addon that does the same."] =
        "Con el despojo automático del juego activado, lo recoge todo en cuanto se abre la ventana de botín, sin esperar a que dibuje cada objeto. La tecla del despojo automático (Mayús al principio) lo cambia como cambia el despojo automático. Desactiva cualquier otro addon que haga lo mismo."
    L["XP and gold"] = "XP y oro"
    L["Per hour and this session"] = "Por hora y en esta sesión"
    L["A small window with the XP and the gold gained this session, how much an hour, and the time to the next level. A session starts when you log in (a reload keeps it); Reset starts it over. Gold counts only money looted, your share in a group too: not mail, auctions, trades, quests or sales. Drag the window to move it."] =
        "Una ventanita con la XP y el oro ganados en esta sesión, cuánto por hora y el tiempo hasta el siguiente nivel. La sesión empieza al entrar al juego (una recarga la conserva); Reiniciar la empieza de nuevo. El oro cuenta solo el dinero despojado, también tu parte en grupo: ni correo, ni subastas, ni comercio, ni misiones, ni ventas. Arrastra la ventana para moverla."
    L["Session"] = "Sesión"
    L["Reset"] = "Reiniciar"
    L["Starts the session over: XP, gold and time from zero."] =
        "Empieza la sesión de nuevo: XP, oro y tiempo desde cero."
    L["XP"] = "XP"
    L["Gold"] = "Oro"
    L["Next level in"] = "Siguiente nivel en"
    L["%s /h"] = "%s /h"
    L["%d h %d min"] = "%d h %d min"
    L["The XP gained this session, and how much an hour. Hidden at the top level."] =
        "La XP ganada en esta sesión y cuánta por hora. Oculta en el nivel máximo."
    L["The money looted this session, and how much an hour: from corpses and chests, your share in a group too. Not mail, auctions, trades, quests or sales to a vendor."] =
        "El dinero despojado en esta sesión y cuánto por hora: de cadáveres y cofres, también tu parte en grupo. Ni correo, ni subastas, ni comercio, ni misiones, ni ventas a un vendedor."
    L["How long to the next level at this session's pace. Hidden at the top level."] =
        "Cuánto falta para el siguiente nivel al ritmo de esta sesión. Oculto en el nivel máximo."
    L["Size of the window, %"] = "Tamaño de la ventana, %"
    L["How big the window is drawn, from 50 to 200; it stays where you placed it."] =
        "El tamaño con que se dibuja la ventana, de 50 a 200; se queda donde la colocaste."
    L["Reset the session"] = "Reiniciar la sesión"
    L["Starts the session over: XP, gold and time from zero. A session also starts each time you log in; a reload keeps it."] =
        "Empieza la sesión de nuevo: XP, oro y tiempo desde cero. También empieza una sesión cada vez que entras al juego; una recarga la conserva."
    L["Undercut"] = "Recortar precio"
    L["Your price in one click"] = "Tu precio con un clic"
    L["With an item in the auction house's Sell tab, a small panel at its right shows the cheapest auction and sets your price in one click: the same, less a percentage or less a fixed amount, both typed in the panel. The same click can post the item too. It never undercuts your own auctions, lets you skip a price far under the next one, and warns when a vendor pays more. Only the game's own Sell tab, not Auctionator's."] =
        "Con un objeto en la pestaña Vender de la casa de subastas, un pequeño panel a su derecha muestra la subasta más barata y pone tu precio con un clic: el mismo, un porcentaje menos o una cantidad fija menos, ambos escritos en el panel. El mismo clic puede publicar también el objeto. Nunca recorta tus propias subastas, deja saltar un precio muy por debajo del siguiente y avisa cuando un vendedor paga más. Solo en la pestaña Vender del juego, no en la de Auctionator."
    L["g"] = "o"
    L["s"] = "p"
    L["c"] = "c"
    L["Cheapest"] = "Más barato"
    L["No auctions to go by."] = "Ninguna subasta de referencia."
    L["It is yours: match it."] = "Es tuya: iguálala."
    L["The next"] = "El siguiente"
    L["Skip it and go by the next"] = "Saltarlo y partir del siguiente"
    L["Skip the cheapest"] = "Saltar el más barato"
    L["The cheapest is far under the next price: a mistake, or bait to make you sell low. Checked, your price goes by the next one, for this item only."] =
        "El más barato está muy por debajo del siguiente precio: un error, o un gancho para que vendas barato. Marcado, tu precio parte del siguiente, solo para este objeto."
    L["Same price"] = "Mismo precio"
    L["Sets the same price as the cheapest."] = "Pone el mismo precio que el más barato."
    L["% less"] = "% menos"
    L["less"] = "menos"
    L["Sets the cheapest price less this percentage."] = "Pone el precio más barato menos este porcentaje."
    L["Percentage"] = "Porcentaje"
    L["How much to take off the cheapest price, from 0 to 99%."] =
        "Cuánto quitar al precio más barato, de 0 a 99%."
    L["Sets the cheapest price less this amount."] = "Pone el precio más barato menos esta cantidad."
    L["Fixed amount"] = "Cantidad fija"
    L["How much to take off the cheapest price: 1g 20s, 50s, 5c. A number alone is copper."] =
        "Cuánto quitar al precio más barato: 1o 20p, 50p, 5c. Un número solo es cobre."
    L["Post it with the same click"] = "Publicar con el mismo clic"
    L["A click on a price also posts the item, with the quantity and the duration in the game's window. When a vendor pays more it only sets the price."] =
        "Un clic en un precio también publica el objeto, con la cantidad y la duración de la ventana del juego. Cuando un vendedor paga más, solo pone el precio."
    L["After the cut"] = "Tras la comisión"
    L["A vendor pays"] = "Un vendedor paga"
    L["A vendor pays more"] = "Un vendedor paga más"
end
