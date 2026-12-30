-- TiboQoL's texts: English as written in the code, Spanish when the language of the Tibo addons
-- (TiboKit.Language: the player's choice, else the client's) is esES or esMX.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

local locale = TiboKit.Language()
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
    L["In a gear plan: %s wears it from level %d."] = "En un plan de equipo: %s lo lleva desde el nivel %d."
    L["In a gear plan: %s wears it."] = "En un plan de equipo: %s lo lleva."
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
    L["Consumable cooldowns"] = "CD de consumibles"
    L["The one they share"] = "El que comparten"
    L["Adds to the tooltip of potions, healthstones, bombs and other consumables the cooldown they share, which the game leaves out: how long it is and what else it stops you using."] =
        "Añade al tooltip de pociones, piedras de salud, bombas y otros consumibles el CD que comparten, que el juego no muestra: cuánto dura y qué más te impide usar."
    L["Shared cooldown: %s (%s)"] = "CD compartido: %s (%s)"
    L["%d h"] = "%d h"
    L["potions"] = "pociones"
    L["bombs and other devices"] = "bombas y otros artefactos"
    L["healthstones, mana gems, runes"] = "piedras de salud, gemas de maná, runas"
    L["soulstones"] = "piedras de alma"
    L["camp objects"] = "objetos de campamento"
    L["campfire kits"] = "kits de hoguera"
    L["Blasted Lands consumables"] = "consumibles de las Tierras Devastadas"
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
    L["Searching..."] = "Buscando..."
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
    L["TiboQoL: %s is off; turn it on on its page."] = "TiboQoL: %s está desactivado; actívalo en su página."
    L["Quest leftovers"] = "Restos de misiones"
    L["Old quest items"] = "Objetos de misión viejos"
    L["A window listing what old quests left in your bags: items of quests you have done, items of quests not done or that a quest gives, items that begin a quest, and odd items with no known use. Leftovers go in one click each; anything doubtful asks the game's own confirmation first. Needs TiboHub and its quest data. Also /tibo qol items."] =
        "Una ventana con lo que las misiones antiguas dejaron en tus bolsas: objetos de misiones que ya hiciste, objetos de misiones sin hacer o que da una misión, objetos que empiezan una misión y objetos raros sin uso conocido. Los restos se van con un clic cada uno; lo dudoso pide antes la confirmación del propio juego. Necesita TiboHub y sus datos de misiones. También /tibo qol items."
    L["TiboHub is missing: install and enable it to see what old quests left in your bags."] =
        "Falta TiboHub: instálalo y actívalo para ver lo que las misiones antiguas dejaron en tus bolsas."
    L["This TiboHub is too old: update it to see what old quests left in your bags."] =
        "Este TiboHub es demasiado antiguo: actualízalo para ver lo que las misiones antiguas dejaron en tus bolsas."
    L["a quest database addon"] = "un addon con una base de datos de misiones"
    L["TiboHub has no quest data: install and enable %s to see what old quests left in your bags."] =
        "TiboHub no tiene datos de misiones: instala y activa %s para ver lo que las misiones antiguas dejaron en tus bolsas."
    L["This quest data cannot list every quest: update %s to see what old quests left in your bags."] =
        "Estos datos de misiones no pueden listar todas las misiones: actualiza %s para ver lo que las misiones antiguas dejaron en tus bolsas."
    L["The game does not say which quests are done or in your log: nothing can be sorted."] =
        "El juego no dice qué misiones están hechas o en tu registro: no se puede clasificar nada."
    L["Quest %d"] = "Misión %d"
    L["%s and %d more"] = "%s y %d más"
    L["Begins %s"] = "Empieza %s"
    L["Done: %s"] = "Hecha: %s"
    L["%s (level %d)"] = "%s (nivel %d)"
    L["needed as an objective"] = "lo pide como objetivo"
    L["given by the quest"] = "lo da la misión"
    L["needed for the quest"] = "hace falta para la misión"
    L["starts it"] = "empieza la misión"
    L["related"] = "relacionado"
    L["not in the quest data"] = "no está en los datos de misiones"
    L["can be repeated"] = "se puede repetir"
    L["done"] = "hecha"
    L["not done, open to you"] = "sin hacer, puedes aceptarla"
    L["not done, not for your class or race"] = "sin hacer, no es para tu clase o raza"
    L["not done"] = "sin hacer"
    L["in your log"] = "en tu registro"
    L["not known"] = "no se sabe"
    L["%s: %s"] = "%s: %s"
    L["%s: %s; %s"] = "%s: %s; %s"
    L["It begins a quest you have not done."] = "Empieza una misión que no has hecho."
    L["Every quest that uses it is done and none can be repeated; it is a quest item with no auction price, and no quest gives it."] =
        "Todas las misiones que lo usan están hechas y ninguna se puede repetir; es un objeto de misión sin precio de subasta, y ninguna misión lo da."
    L["A quest that uses it is not done, can be repeated or is not in the quest data."] =
        "Una misión que lo usa está sin hacer, se puede repetir o no está en los datos de misiones."
    L["A quest gives it as a reward."] = "Una misión lo da como recompensa."
    L["Its quests are done, but it is not shown to be only a quest's (game class Quest, no auction price): it may be an ordinary item."] =
        "Sus misiones están hechas, pero no consta que sea solo de una misión (clase de objeto Misión, sin precio de subasta): puede ser un objeto corriente."
    L["Quests that use it:"] = "Misiones que lo usan:"
    L["Quests that give it:"] = "Misiones que lo dan:"
    L["Vendor price: %s"] = "Precio de vendedor: %s"
    L["Auction price: %s"] = "Precio de subasta: %s"
    L["In your bags: %d"] = "En tus bolsas: %d"
    L["A quest gives it: %s"] = "La da una misión: %s"
    L["It may be an ordinary item, one that can be sold or used."] =
        "Puede ser un objeto corriente, de los que se venden o se usan."
    L["No quest uses it; no use, sale or auction price known."] =
        "Ninguna misión lo usa; no se le conoce uso, venta ni precio de subasta."
    L["The game does not let this addon pick items up: nothing deleted."] =
        "El juego no deja a este addon coger objetos: no se ha eliminado nada."
    L["Your cursor is holding something: put it down first. Nothing deleted."] =
        "Tu cursor lleva algo: suéltalo antes. No se ha eliminado nada."
    L["%s is no longer in your bags."] = "%s ya no está en tus bolsas."
    L["%s is busy: try again in a moment. Nothing deleted."] =
        "%s está ocupado: inténtalo de nuevo en un momento. No se ha eliminado nada."
    L["%s could not be picked up: nothing deleted."] = "No se ha podido coger %s: no se ha eliminado nada."
    L["%s is no longer a leftover: the list is drawn again."] = "%s ya no es un resto: la lista se dibuja de nuevo."
    L["Deleted %s."] = "Eliminado: %s."
    L["Delete %s? This cannot be undone."] = "¿Eliminar %s? No se puede deshacer."
    L["Delete"] = "Eliminar"
    L["Cancel"] = "Cancelar"
    L["%s has changed: the list is drawn again."] = "%s ha cambiado: la lista se dibuja de nuevo."
    L["The game's confirmation cannot be shown: nothing deleted."] =
        "No se puede mostrar la confirmación del juego: no se ha eliminado nada."
    L["Confirm in the game's dialog to delete %s."] = "Confirma en el diálogo del juego para eliminar %s."
    L["%s is kept: forget kept items on this module's page."] =
        "%s se conserva: olvida los objetos conservados en la página de este módulo."
    L["Leftovers"] = "Restos"
    L["Quest items with no auction price: every quest that uses them is done, none can be repeated, and no quest gives them. Deleted at once, no question asked."] =
        "Objetos de misión sin precio de subasta: todas las misiones que los usan están hechas, ninguna se puede repetir y ninguna misión los da. Se eliminan al momento, sin preguntar."
    L["Doubtful"] = "Dudosos"
    L["A quest that uses them is not done (abandoned or never taken: the game does not say which) or can be repeated, a quest gives them, or they may be ordinary items that can be sold or used. Check before deleting: the game asks first."] =
        "Una misión que los usa está sin hacer (abandonada o nunca aceptada: el juego no dice cuál) o se puede repetir, una misión los da, o pueden ser objetos corrientes que se venden o se usan. Compruébalo antes de eliminar: el juego pregunta antes."
    L["Starts a quest"] = "Empiezan una misión"
    L["They begin a quest you have not done. Use one to read the quest."] =
        "Empiezan una misión que no has hecho. Usa uno para leer la misión."
    L["No known use"] = "Sin uso conocido"
    L["Quest, key and odd items that no quest uses, with no use, vendor price or auction price known. Only known uses are ruled out: the game asks first."] =
        "Objetos de misión, llaves y objetos raros que ninguna misión usa, sin uso, precio de vendedor ni precio de subasta conocidos. Solo se descartan los usos conocidos: el juego pregunta antes."
    L["Deletes one stack of it now. It cannot be undone."] = "Elimina un montón ahora. No se puede deshacer."
    L["Picks one stack of it up and asks the game's confirmation to delete it."] =
        "Coge un montón y pide la confirmación del juego para eliminarlo."
    L["Keep"] = "Conservar"
    L["Hides this item from the list from now on, on this character. Forget kept items on this module's page."] =
        "Oculta este objeto de la lista a partir de ahora, en este personaje. Olvida los objetos conservados en la página de este módulo."
    L["%s (%d)"] = "%s (%d)"
    L["Nothing to clean up: no item in your bags is left from an old quest."] =
        "Nada que limpiar: ningún objeto de tus bolsas es resto de una misión antigua."
    L["Delete next"] = "Eliminar siguiente"
    L["Deletes the first item of this list, one stack per click. It cannot be undone."] =
        "Elimina el primer objeto de esta lista, un montón por clic. No se puede deshacer."
    L["Opens the window that lists what old quests left in your bags. Also /tibo qol items."] =
        "Abre la ventana con lo que las misiones antiguas dejaron en tus bolsas. También /tibo qol items."
    L["Open"] = "Abrir"
    L["Off"] = "Desactivado"
    L["Items kept"] = "Objetos conservados"
    L["The items you chose to keep are hidden from the window on this character. A click forgets them all, so they are listed again."] =
        "Los objetos que elegiste conservar no aparecen en la ventana en este personaje. Un clic los olvida todos, y vuelven a aparecer."
    L["Forget %d"] = "Olvidar %d"
    L["Quest types"] = "Tipos de misión"
    L["Your quests by kind"] = "Tus misiones por tipo"
    L["A window sorting the quests in your log: kept for later, dungeon and raid, leading to a dungeon, class, profession, chain and open world, with elite, PvP, event, complete, upgrade reward and planned gear tags. Abandon a quest or a whole group, always after a confirmation naming each quest. Needs TiboHub and its quest data. Also /tibo qol quests."] =
        "Una ventana que ordena las misiones de tu registro: guardadas para más tarde, mazmorra y banda, que llevan a una mazmorra, clase, profesión, cadena y mundo abierto, con etiquetas de élite, JcJ, evento, completada, recompensa mejor y equipo previsto. Abandona una misión o un grupo entero, siempre tras una confirmación que nombra cada misión. Necesita TiboHub y sus datos de misiones. También /tibo qol quests."
    L["TiboHub is missing: install and enable it to sort your quests."] =
        "Falta TiboHub: instálalo y actívalo para ordenar tus misiones."
    L["This TiboHub is too old: update it to sort your quests."] =
        "Este TiboHub es demasiado antiguo: actualízalo para ordenar tus misiones."
    L["TiboHub has no quest data: install and enable %s to sort your quests."] =
        "TiboHub no tiene datos de misiones: instala y activa %s para ordenar tus misiones."
    L["The game does not show your quest log to this addon: nothing can be sorted."] =
        "El juego no muestra tu registro de misiones a este addon: no se puede ordenar nada."
    L["elite"] = "élite"
    L["PvP"] = "JcJ"
    L["event"] = "evento"
    L["complete"] = "completada"
    L["upgrade reward"] = "recompensa mejor"
    L["gear planned for %s"] = "equipo previsto para %s"
    L["%s plans to wear %s from level %d."] = "%s prevé llevar %s desde el nivel %d."
    L["%s plans to wear %s."] = "%s prevé llevar %s."
    L["Raid: %s"] = "Banda: %s"
    L["A dungeon quest (the game's tag)"] = "Una misión de mazmorra (la etiqueta del juego)"
    L["A raid quest (the game's tag)"] = "Una misión de banda (la etiqueta del juego)"
    L["%s (%s)"] = "%s (%s)"
    L["Leads to %s"] = "Lleva a %s"
    L["%s, optional"] = "%s, opcional"
    L["A step toward %s"] = "Un paso hacia %s"
    L["Next: %s"] = "Siguiente: %s"
    L["Follows an earlier quest"] = "Sigue a una misión anterior"
    L["a dungeon database addon"] = "un addon con una base de datos de mazmorras"
    L["In combat: nothing abandoned."] = "En combate: no se ha abandonado nada."
    L["The game does not let this addon abandon quests: nothing abandoned."] =
        "El juego no deja a este addon abandonar misiones: no se ha abandonado nada."
    L["Abandoned %d."] = "Abandonadas: %d."
    L["Abandoned %d of %d: the others had left the log or that group, were kept, or could not be abandoned."] =
        "Abandonadas %d de %d: las demás habían salido del registro o de ese grupo, se guardaron o no se podían abandonar."
    L["Abandon"] = "Abandonar"
    L["[%d] %s"] = "[%d] %s"
    L["The game's confirmation cannot be shown: nothing abandoned."] =
        "No se puede mostrar la confirmación del juego: no se ha abandonado nada."
    L["Every quest of this group is ready to hand in, rewards planned gear, or the game does not say: nothing to abandon."] =
        "Todas las misiones de este grupo están listas para entregar, recompensan equipo previsto, o el juego no lo dice: nada que abandonar."
    L["Abandon this quest? This cannot be undone."] = "¿Abandonar esta misión? No se puede deshacer."
    L["Abandon these %d quests? This cannot be undone."] = "¿Abandonar estas %d misiones? No se puede deshacer."
    L["%d more are not abandoned now: abandon them in another click."] =
        "Otras %d no se abandonan ahora: abandónalas en otro clic."
    L["Left out, ready to hand in or not known: %s"] = "Fuera, listas para entregar o sin saberlo: %s"
    L["%s: rewards gear planned for %s"] = "%s: recompensa equipo previsto para %s"
    L["Left out, rewarding gear planned for a character: %s"] =
        "Fuera, recompensan equipo previsto para un personaje: %s"
    L["Confirm in the dialog to abandon."] = "Confirma en el diálogo para abandonar."
    L["Keep for later"] = "Guardar para más tarde"
    L["Quests you marked to keep. Unmark one to abandon it."] =
        "Misiones que marcaste para guardar. Desmarca una para abandonarla."
    L["Dungeon and raid"] = "Mazmorra y banda"
    L["Quests done inside a dungeon or a raid."] = "Misiones que se hacen dentro de una mazmorra o una banda."
    L["Leads to a dungeon"] = "Lleva a una mazmorra"
    L["Steps and breadcrumbs of a dungeon's or a raid's quest."] =
        "Pasos y misiones de enlace de una misión de mazmorra o de banda."
    L["Class"] = "Clase"
    L["Your class's quests."] = "Las misiones de tu clase."
    L["Profession"] = "Profesión"
    L["Quests of a profession or a skill."] = "Misiones de una profesión o una habilidad."
    L["Chain"] = "Cadena"
    L["Quests that lead to others, or follow an earlier one."] = "Misiones que llevan a otras, o que siguen a una anterior."
    L["Open world"] = "Mundo abierto"
    L["Everything else."] = "Todo lo demás."
    L["Asks first, naming the quest. It cannot be undone."] = "Pregunta antes, nombrando la misión. No se puede deshacer."
    L["Moves the quest to Keep for later, on this character, where it cannot be abandoned. Uncheck it to put it back."] =
        "Mueve la misión a Guardar para más tarde, en este personaje, donde no se puede abandonar. Desmárcalo para devolverla."
    L["Dungeon chains are not known: install and enable %s to see which quests lead to a dungeon. Dungeon and raid quests go by the game's own tags."] =
        "No se conocen las cadenas de mazmorras: instala y activa %s para ver qué misiones llevan a una mazmorra. Las misiones de mazmorra y de banda van por las etiquetas del propio juego."
    L["Abandoned %d: %d still in your log."] = "Abandonadas %d: %d siguen en tu registro."
    L["Your quest log is empty."] = "Tu registro de misiones está vacío."
    L["Abandon all"] = "Abandonar todas"
    L["Asks first, naming every quest it will abandon; quests ready to hand in or rewarding planned gear are left out. It cannot be undone."] =
        "Pregunta antes, nombrando cada misión que abandonará; las misiones listas para entregar o que recompensan equipo previsto quedan fuera. No se puede deshacer."
    L["Opens the window that sorts the quests in your log. Also /tibo qol quests."] =
        "Abre la ventana que ordena las misiones de tu registro. También /tibo qol quests."
    L["Quests kept"] = "Misiones guardadas"
    L["The quests you keep for later, on this character. A click forgets them all, so they go back to their groups."] =
        "Las misiones que guardas para más tarde, en este personaje. Un clic las olvida todas, y vuelven a sus grupos."
    -- Rested.lua. (Well Rested and Legacy keep their English names: what a Spanish client calls them was not seen in game.)
    L["Well Rested rank %d for characters not read yet"] =
        "Rango %d de Well Rested para los personajes aún no leídos"
    L["Well Rested rank (Legacy) of the characters not read yet"] =
        "Rango de Well Rested (Legacy) de los personajes aún no leídos"
    L["Well Rested (Legacy)"] = "Well Rested (Legacy)"
    L["The rank of the Legacy perk Well Rested assumed for the characters whose own has not been read yet; each rank adds 4% to how much rested XP a character keeps and how fast it fills. A character's own rank is read when you log in on it. 0: none. On all your characters. Also /tibo rested <0-5>."] =
        "El rango de la ventaja de Legacy Well Rested que se supone a los personajes cuyo rango aún no se ha leído; cada rango suma un 4% a cuánta XP de descanso guarda un personaje y a lo rápido que se llena. El rango de cada personaje se lee cuando te conectas con él. 0: ninguno. En todos tus personajes. También /tibo rested <0-5>."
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
    L["every character's rested XP and when it's full; a number sets the Well Rested rank (Legacy) of characters not read yet"] =
        "la XP de descanso de cada personaje y cuándo está llena; un número fija el rango de Well Rested (Legacy) de los personajes aún no leídos"
    L["Well Rested %d"] = "Well Rested %d"
    L["Every character's"] = "La de cada personaje"
    L["Records each character's rested XP while you play it, and lists them all in a window: how much each has now, worked out since it logged out, and how long until it's full. Turned off, nothing is recorded; what was is kept."] =
        "Registra la XP de descanso de cada personaje mientras juegas con él, y los muestra todos en una ventana: cuánta tiene ahora cada uno, calculada desde que se desconectó, y cuánto falta para que esté llena. Desactivado, no se registra nada; lo ya registrado se conserva."
    L["Opens the window with every character's rested XP. Also /tibo rested."] =
        "Abre la ventana con la XP de descanso de cada personaje. También /tibo rested."

    -- Tour.lua
    L["Welcome to TiboQoL"] = "Te damos la bienvenida a TiboQoL"
    L["Small helpers for every day. Each line is one: its switch turns it on or off, and a click opens its "
        .. "page. The next cards go through them."] =
        "Pequeñas ayudas para el día a día. Cada línea es una: su interruptor la activa o desactiva, y un clic "
            .. "abre su página. Las próximas tarjetas las recorren."
    L["click a module."] = "haz clic en un módulo."
    L["On your next flight, a bar says where to and the time left. Move, on this page, shows a sample one: "
        .. "drag it to where you want it."] =
        "En tu próximo vuelo, una barra te dirá adónde vas y cuánto falta. Mover, en esta página, enseña una de "
            .. "muestra: arrástrala adonde la quieras."
    L["It sees enemies by their nameplates, so turn on the game's enemy ones. Here you choose the sound, "
        .. "the message, the list, and from how many levels below you to ignore them."] =
        "Ve a los enemigos por sus placas de nombre, así que activa las de enemigos en el juego. Aquí eliges el "
            .. "sonido, el mensaje, la lista y desde cuántos niveles por debajo ignorarlos."
    L["Drop an item on the button on your screen, and each click disenchants another copy from your bags. "
        .. "Here you can give it a key. Only a character who knows Disenchant sees it."] =
        "Suelta un objeto en el botón de tu pantalla y cada clic desencanta otra copia de tus bolsas. Aquí puedes "
            .. "darle una tecla. Solo lo ve un personaje que sepa desencantar."
    L["With the game's auto loot on, a corpse is emptied at once instead of item by item. There is nothing "
        .. "to set."] =
        "Con el botín automático del juego activado, vacías un cadáver de golpe en vez de objeto a objeto. No hay "
            .. "nada que configurar."
    L["Point at a potion or a healthstone in your bags: a new line says what else you can't use after it, "
        .. "and for how long."] =
        "Pasa el ratón por una poción o una piedra de salud de tus bolsas: una línea nueva dice qué más no podrás "
            .. "usar después, y durante cuánto tiempo."
    L["A small window with what you gain an hour and the time to your next level: good for comparing places "
        .. "to level or farm. Drag it to move it; Reset starts counting again."] =
        "Una ventanita con lo que ganas por hora y lo que falta para subir: sirve para comparar sitios donde "
            .. "subir o farmear. Arrástrala para moverla; Reiniciar empieza a contar de nuevo."
    L["Open lists your characters with their rested XP and when it will be full, to know which one to play. "
        .. "Each appears once you have logged in on it. Also /tibo rested."] =
        "Abrir muestra tus personajes con su XP de descanso y cuándo estará llena, para saber con cuál jugar. "
            .. "Cada uno aparece cuando has entrado con él. También con /tibo rested."
    L["At the auction house, put an item in the Sell tab: a panel beside it has the cheapest auction, and "
        .. "one click sets your price just under it."] =
        "En la casa de subastas, pon un objeto en la pestaña de vender: un panel al lado enseña la subasta más "
            .. "barata, y un clic pone tu precio justo por debajo."
    L["Open lists the old quest items filling your bags, from those that are surely useless to the doubtful "
        .. "ones. Nothing is deleted until you click. It needs TiboHub and QuestieDB."] =
        "Abrir muestra los objetos de misiones viejas que llenan tus bolsas, desde los que seguro que sobran "
            .. "hasta los dudosos. No se borra nada hasta que haces clic. Necesita TiboHub y QuestieDB."
    L["Is your quest log full? Open sorts it by kind: dungeon, class, profession, chain. Mark the ones to "
        .. "keep and abandon the rest by group; it always asks first. It needs TiboHub and QuestieDB."] =
        "¿Tienes el registro de misiones lleno? Abrir lo ordena por tipo: mazmorra, clase, profesión, cadena. "
            .. "Marca las que quieres guardar y abandona el resto por grupos; siempre pregunta antes. Necesita "
            .. "TiboHub y QuestieDB."
    L["The minimap button, and the size, theme and language of every Tibo window. This tour is here too, in "
        .. "Look."] =
        "El botón del minimapa, y el tamaño, el tema y el idioma de todas las ventanas Tibo. Esta visita también "
            .. "está aquí, en Aspecto."
end
