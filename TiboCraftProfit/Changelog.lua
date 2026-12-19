local addonName, ns = ...

-- "What's new" popup, shown once after an update. Add an entry at the top for each release, and its Spanish to
-- ns.ChangelogSpanish: [version] = { note, ... }, a note for each English one, in the same order. A note is too long
-- to be its own key in Locale.lua, so a version's Spanish is kept whole, beside it; a client in Spanish (ns.Spanish)
-- reads it, and the English where a version has none.
-- TiboCraftProfitDB.changelogSeen is the newest version the player has been shown; a fresh install
-- skips the popup and just records it.
-- License: GPL-3.0-or-later.
local L = ns.L

ns.Changelog = {
  { "0.3.5", {
    "TiboCraftProfit is based on Profit, by seth, and is now an addon of its own. Its commands are /tcp and " ..
      "/tibocraftprofit, not /prof or /profit. The Auctionator shopping list it makes is named " ..
      "\"TiboCraftProfit\". It doesn't read Profit's saved data (favorites, settings, recordings): open " ..
      "each profession window once again.",
    "TiboCraftProfit now needs TiboKit, which draws the windows of every Tibo addon: install it. Every " ..
      "TiboCraftProfit window has its look (not tested in game).",
    "Disenchant tab: every craft priced as if you disenchanted it and sold the materials (Sell: AH, or Safe " ..
      "with AHledger), in place of the Crafts tab's Disenchant column. Its Enchanting column says whether the " ..
      "item binds on pickup or on equip, in green when one of your characters can disenchant it. One result " ..
      "only keeps the crafts that always give the same material. Disenchant from AH lists what each item " ..
      "gives, in green what your SkillUp Forever Enchanting route still needs. Not tested in game.",
    "Flow tab: what you hold and what each sale really made, first in, first out. TiboCraftProfit logs your " ..
      "crafts and disenchants, and Journalator your purchases, sales, deposits and returns, so materials bought, " ..
      "crafted, mailed to an enchanter, disenchanted and sold as dust carry the cost of the whole chain. One row " ..
      "per item: how many you have, what one cost you on average, what one sells for today and the margin that " ..
      "leaves, the lowest price to list it at not to lose, the price of the last one sold and of the last one that " ..
      "came back unsold, and how many sold in the period with their profit. The status bar sums up your stock at " ..
      "cost and at today's price, and the period's sales, profit and net. Pick all time or the last 7 or 30 days. " ..
      "Right-click an item to take it out of the flow (gear you wear), one after another. Select one for all of it " ..
      "spelled out, by where it came from, or to write off stock that left without a sale (it asks how many, and " ..
      "Undo takes it back). Show: Not in the flow lists what you bought or sold that it leaves out, and what you " ..
      "took out: right-click one there to put it back in. A right-click on Profit's title shows it for each one " ..
      "sold instead of all of them. Not tested in game.",
    "With AHledger: a Stock column (days for what's listed, plus your batch, to sell), the usual price in " ..
      "recipe details, a red ^ on a price well above it, and Sell: Safe, which counts the auction house only " ..
      "for items that sell fast, at no more than their usual price, and the vendor otherwise, so sorting by " ..
      "Profit ranks low-risk crafts.",
    "Batches: the list's money is for a batch, set as a number of crafts, gold to spend, gold to earn or Best " ..
      "batch; right-click a money column's title for one craft instead. New Gold/h, Time, % (profit over " ..
      "cost) and Crafts columns. A red ! means fewer materials were listed than the batch needs.",
    "Best batch: where to stop buying, at the first of a material's price jump, a thinning margin, your gold, " ..
      "the materials listed and, with AHledger, what sells in a few days. Recipe details show the batch sizes " ..
      "and which limit stopped it.",
    "Market depth: TiboCraftProfit keeps every auction it sees of each material and prices a batch cheapest " ..
      "first, so one cheap listing doesn't set the price of a whole batch. Scan materials, with the auction " ..
      "house open, searches each material of the listed recipes.",
    "Craft materials: Cheapest makes a material yourself when that's cheaper, Best gold/h only when that pays " ..
      "more per hour, Fastest buys everything.",
    "Shopping list, in a recipe's details: fills Auctionator's list with the batch's auction materials, less " ..
      "what you and your other characters hold, with what you can make broken down when that's cheaper. " ..
      "The details then name the vendor materials, and the crafted item is searched too, to refresh its price.",
    "Recipe details open with the batch's figures (profit, materials, sale, gold per hour, what you'd make if it " ..
      "doesn't sell) and a Confidence score from 0 to 10 (also a Conf column), then the materials and whether it " ..
      "will sell: a suggested price, how long to post for, what you get back if it doesn't sell, " ..
      "and a warning when a price is from a previous day. With Journalator, your last sale and return and what " ..
      "you paid for each material. Also the materials made along the way, and how many crafts pay back a " ..
      "trainer's fee.",
    "Filters: Known by my characters (your other characters' recipes, each added when it logs in), Known + " ..
      "available (what you can learn now from a trainer or a pattern on sale) in place of Known + trainable, " ..
      "and Profitable only, Skill-ups only and Confident only. The Skill column names where a pattern comes " ..
      "from, with a book when a trainer can teach it now and a coin when its pattern is on the auction house. " ..
      "The window keeps its filters, sort and batch for each character.",
    "With SkillUp Forever: the trainer levels, fees and pattern sources TiboCraftProfit hasn't recorded, and " ..
      "/tcp path, which levels Enchanting and another profession together, disenchanting your crafts once " ..
      "Enchanting can. Not tested in game.",
    "The Professions window shows how many crafts Create All makes and how long they take.",
    "Until Auctionator has scanned and your professions are read, the window says which step is missing. " ..
      "Point at a column's title or a dropdown for what it means. Not tested in game.",
    "Settings: a panel beside the window, on its right, or on its left when the screen has no room there; " ..
      "with room on neither side, the window moves over for it. Open " ..
      "it with Settings at the top of the window, /tcp config or a right-click on the minimap button. Its pages " ..
      "are Filters (the window's tab's), Prices (Craft materials, Best batch's limits, what shopping lists leave " ..
      "out), " ..
      "Selling (AHledger's Stock colors and prices), Layout (which columns and details show) and General " ..
      "(tooltips, the minimap button, a switch for each optional addon, and TiboKit's Look: the size and theme " ..
      "of every Tibo window); point at a setting for what it does. Left open, it opens again with the window. " ..
      "Not tested in game.",
    "One line above the list has the search, which recipes it lists, the profession, Batch, Sell and Scan " ..
      "materials, at the same place on every tab. The tab's other filters (Profitable only, Skill-ups only, " ..
      "Confident only, One result only) are on the Filters page of Settings, which the line's Filters " ..
      "button opens: its number is how many of them you've changed, and pointing at it names them. Reset, shown " ..
      "only then, sets back every filter of the tab. The recipe's name is the list's first column, and Cost, Sells " ..
      "for and Time start hidden: the details give them, and Layout in Settings shows them. Not tested in game.",
    "Every Tibo window fits the screen and opens where you left it. /tibo scale 70-150, or Window size on the " ..
      "General page of Settings, sets how big they are all drawn; a window shrinks further when the screen has " ..
      "no room for it. Not tested in game.",
    "Rested XP: /tcp rested opens TiboKit's /tibo rested, every character's rested XP and when it's full, " ..
      "counting your Well Rested rank.",
    "The minimap button is now drawn by TiboKit, like the other Tibo addons' buttons, and keeps its place. " ..
      "TiboCraftProfit no longer uses LibDBIcon, so minimap button collectors no longer gather it. The game's " ..
      "addon menu, by the minimap, opens the window too (not tested in game).",
    "Updated for client build 70959 and its November hotfixes: tailoring bags take one more bolt, campsite " ..
      "recipes turn grey sooner, and crafted bind on pickup armor sells to vendors for about half. Vendor " ..
      "prices and the materials of recipes you know come from the game when they differ from the data. Any " ..
      "enchanter can disenchant anything in WoW Forever, so Disenchant from AH no longer leaves out gear above " ..
      "your skill, and three brackets of gear give Forever's own disenchant results.",
    "Auctionator is now optional: TiboCraftProfit needs TiboKit and TiboHub, which reads Auctionator, AHledger " ..
      "and Journalator for it. Without an auction price addon it still lists your recipes, without prices, and " ..
      "the window says one is needed. Not tested in game.",
    "/tcp path works on a client in another language than English: SkillUp Forever's professions are told " ..
      "apart by their skill line, not their name. Not tested in game.",
    "When SkillUp Forever's routes or recipes change, TiboCraftProfit reads its trainer levels and pattern " ..
      "sources again, and an open /tcp path window is drawn again. Not tested in game.",
    "With Journalator and Auctionator, your last sale and return in recipe details follow a new sale or posting " ..
      "at once, not a minute later. Not tested in game.",
    "Your professions are read on a client in Spanish too, so what needs them works there: your recipes, your " ..
      "skill, the trainer levels it records, and the Disenchant from AH filter, which needs Enchanting. Not tested " ..
      "in game.",
    "Your Master Chef and Bartering ranks (Legacy perks) are read from the character you play, not set in " ..
      "Settings: Master Chef's extra items count in Cooking's profit, and Bartering's discount in vendor prices. " ..
      "Not tested in game.",
    "Recipes to resell, a new filter on the Crafts tab: recipes a vendor sells for gold that the auction house " ..
      "asks at least 1 gold more for, after the cut, seen there in the last 7 days, with today's price beside the " ..
      "usual one: the middle of AHledger's sales when it has them, else of each day's lowest price Auctionator saw. " ..
      "Recipes whose vendors want a reputation your character doesn't have are left out and counted. Select one for " ..
      "every vendor that sells it, with its zone and coordinates (from QuestieDB, if installed) and what it had when " ..
      "you last opened its window (a recipe it was sold out of says so), the reputation it needs and yours, how fast " ..
      "it sells (with AHledger) and the deposit a listing loses if it doesn't sell. Show on the map marks the vendor " ..
      "with the game's waypoint. A Listed column can be turned on in Settings, General. Not tested in game.",
    "Recipes to resell, with Shortest Path Forever (optional): how long each vendor takes to reach from where you " ..
      "are, to sort by, and a route in the quickest order through the vendors of the recipes you tick with a " ..
      "right-click, or all at once with the tick over them. Not tested in game.",
    "An alert when the vendor you open sells a recipe worth reselling, across the screen and with a sound, " ..
      "and a green border on it in the vendor's window, with the gold it makes. The others the vendor has few of get " ..
      "a yellow one, with a ? when there's no auction price yet. Settings, General turns each off and " ..
      "has the least profit and the oldest auction price to list, alert of or mark. Not tested in game.",
    "Point at an item's icon, in the list or in the details, for its tooltip: on Crafts and Disenchant, the item a " ..
      "recipe makes. Not tested in game.",
    "One Auctionator shopping list, \"TiboCraftProfit\", replaced each time, instead of one for each recipe. Settings, " ..
      "Prices, Shopping lists made (or /tcp lists) deletes every one it made, the old ones too, after asking. Your own and other addons' stay. " ..
      "Not tested in game.",
  } },
  { "0.3.4", {
    "Craft costs in item tooltips: any item a profession makes shows what it costs to craft, from the " ..
      "cheapest recipe you know, or the cheapest of any (marked \"not known\") if you know none. " ..
      "Hold Shift for the reagents and the profit from selling it on the auction house. " ..
      "/tcp tooltip turns this off along with disenchant values.",
  } },
  { "0.3.3", {
    "Where to learn recipes: recipe details now say where a recipe or its pattern drops, which vendor " ..
      "sells it, or which quest gives it, from Zockify's WoW Forever recipe database.",
    "About 250 recipes Profit could only guess were taught by trainers are now confirmed, most with " ..
      "the skill needed to learn them, and recipes that come from drops or quests are no longer listed " ..
      "as trainable.",
    "Updated for client build 70888 and the November hotfixes: Minor Arcane Elixir and Iron Grenade " ..
      "sell for less, Coarse Grinding Stone gives skill-ups to 90, and Tanning Rack is learned at 125.",
  } },
  { "0.3.2", {
    "Updated for the live release of WoW Forever (build 70790): recipe skill levels and colors, " ..
      "tools and items now match the live game.",
    "The minimap button now uses the standard LibDBIcon library, so minimap button collectors " ..
      "(and the addon compartment, where there is one) can tidy it away like other addons' buttons. " ..
      "It keeps its place on the minimap.",
  } },
  { "0.3.1", {
    "Vendor flips: a new \"Sell\" choice next to the profession filter. \"Sell: Vendor\" ranks crafts by " ..
      "what a vendor pays for them instead of the auction house, and \"Sell: Highest\" uses whichever pays " ..
      "more, marking prices from a vendor with \"(vendor)\".",
    "Materials you can make yourself are priced at their crafting cost when that's cheaper than buying " ..
      "them, e.g. Bolts of Woolen Cloth from Wool Cloth. Recipe details show what they're crafted from.",
    "Favorites: point at a recipe and click the star on its left (or right-click the recipe), then pick " ..
      "\"Favorites\" in the filter to see just those. Favorites are saved per character.",
  } },
  { "0.3.0", {
    "Disenchanting! Item tooltips show the estimated disenchant value of weapons and armor, based on " ..
      "Auctionator prices for the materials. Hold Shift to see each material with its chance and price. " ..
      "Turn it off with /tcp tooltip.",
    "Enchanters get a \"Disenchant from AH\" choice in the filter: gear on the auction house worth more " ..
      "disenchanted than it costs, from your last Auctionator scan, leaving out items above your " ..
      "Enchanting skill. Click an item with the auction house open to search for it.",
    "New Disenchant column: the profit from crafting an item to disenchant instead of selling it.",
    "Recipe details list what crafted gear disenchants into, and say when disenchanting beats selling.",
    "TiboCraftProfit records what your disenchants give. If one gives something it didn't expect, it asks " ..
      "you to share your /tcp export so the data can be fixed. /tcp testdisenchant shows that popup " ..
      "after your next disenchant, to try it.",
    "The Profit column fits its numbers, leaving more room for recipe names, and its header no longer " ..
      "runs into the next one.",
    "/tcp debug opens a window you can copy from, and includes the addon version.",
    "More vendor items recorded, including several fish and patterns. Data updated for client build 70245.",
  } },
  { "0.2.3", {
    "New \"Known + trainable\" filter: recipes you know plus ones a trainer teaches at your skill, " ..
      "leaving out recipes only learned from patterns.",
    "This window: what's new in each update. Reopen it with /tcp changelog.",
    "Trainer skill levels for 32 Blacksmithing and 12 Mining recipes.",
    "A few more vendor items (Thunder Ale, Rhapsody Malt and some patterns) are priced at the vendor.",
  } },
  { "0.2.2", {
    "/tcp debug shows which game features TiboCraftProfit can use on your client; include it in bug reports.",
    "Recipe and item data updated for client build 70170.",
  } },
  { "0.2.1", {
    "Trainer skill levels for 25 Tailoring recipes, from a player's recordings.",
  } },
  { "0.2.0", {
    "Dropdowns for the filter and profession, with a \"Main professions\" choice.",
    "The window opens on Known only, with the Profit column first.",
    "The Skill column shows whether a recipe comes from a trainer, a pattern or both.",
    "Prices use gold, silver and copper icons.",
  } },
}

ns.ChangelogSpanish = {
  ["0.3.5"] = {
    "TiboCraftProfit se basa en Profit, de seth, y ahora es un addon propio. Sus comandos son /tcp y " ..
      "/tibocraftprofit, no /prof ni /profit. La lista de compras de Auctionator que crea se llama " ..
      "\"TiboCraftProfit\". No lee los datos guardados de Profit (favoritas, ajustes, registros): vuelve a " ..
      "abrir cada ventana de profesión.",
    "TiboCraftProfit necesita ahora TiboKit, que dibuja las ventanas de todos los addons Tibo: instálalo. Todas " ..
      "las ventanas de TiboCraftProfit tienen su aspecto (sin probar en el juego).",
    "Pestaña Desencantar: cada fabricación valorada como si la desencantaras y vendieras los materiales (Venta: " ..
      "subasta, o segura con AHledger), en lugar de la columna Desencantar de la pestaña Fabricar. Su columna " ..
      "Encantamiento dice si el objeto se liga al recogerlo o al equiparlo, en verde cuando uno de tus personajes " ..
      "puede desencantarlo. Solo un resultado deja solo las fabricaciones que siempre dan el mismo material. Para " ..
      "desencantar muestra lo que da cada objeto, en verde lo que aún necesita tu ruta de Encantamiento de SkillUp " ..
      "Forever. Sin probar en el juego.",
    "Pestaña Flujo: lo que tienes y lo que ganó de verdad cada venta, por orden de llegada: lo primero que entra " ..
      "es lo primero que sale. TiboCraftProfit registra tus fabricaciones y desencantamientos, y Journalator tus " ..
      "compras, ventas, depósitos y devoluciones, así que los materiales comprados, fabricados, enviados por correo " ..
      "a un encantador, desencantados y vendidos como polvo llevan el coste de toda la cadena. Una fila por objeto: " ..
      "cuántos tienes, lo que te costó uno de media, por cuánto se vende uno hoy y el margen que deja, el precio más " ..
      "bajo al que ponerlo para no perder, el precio del último vendido y del último que volvió sin venderse, y " ..
      "cuántos se vendieron en el periodo con su beneficio. La barra de estado resume tu stock a su coste y al " ..
      "precio de hoy, y las ventas, el beneficio y el neto del periodo. Elige todo o los últimos 7 o 30 días. " ..
      "Haz clic derecho en un objeto para sacarlo del flujo (equipo que llevas), uno tras otro. Selecciona uno para " ..
      "verlo todo explicado, por su origen, o para dar de baja stock que salió sin venderse (pregunta cuántos, y " ..
      "Deshacer lo anula). Ver: fuera del flujo lista lo que compraste o vendiste y el flujo deja fuera, y lo que " ..
      "sacaste: haz clic derecho en uno allí para volver a meterlo. Un clic derecho en el título de Beneficio lo " ..
      "muestra por unidad vendida en vez de para todas. Sin probar en el juego.",
    "Con AHledger: una columna Stock (los días que tarda en venderse lo que hay en venta más tu lote), el precio " ..
      "habitual en los detalles de la receta, un ^ rojo en un precio muy por encima de él, y Venta: segura, que " ..
      "cuenta la casa de subastas solo para objetos que se venden rápido, a no más de su precio habitual, y el " ..
      "vendedor en los demás, así que ordenar por Beneficio pone delante las fabricaciones de poco riesgo.",
    "Lotes: el dinero de la lista es el de un lote, fijado como un número de fabricaciones, oro a gastar, oro a " ..
      "ganar o Mejor lote; haz clic derecho en el título de una columna de dinero para verlo por fabricación. " ..
      "Nuevas columnas Oro/h, Tiempo, % (beneficio sobre el coste) y Cant. Un ! rojo indica que había en venta " ..
      "menos materiales de los que necesita el lote.",
    "Mejor lote: dónde dejar de comprar, en lo primero que llegue: un salto en el precio de un material, un margen " ..
      "que se estrecha, tu oro, los materiales en venta y, con AHledger, lo que se vende en pocos días. Los " ..
      "detalles de la receta muestran los tamaños de lote y qué límite lo detuvo.",
    "Profundidad del mercado: TiboCraftProfit guarda cada subasta que ve de cada material y valora un lote " ..
      "empezando por la más barata, así que una sola subasta barata no fija el precio de todo un lote. Buscar " ..
      "materiales, con la casa de subastas abierta, busca cada material de las recetas de la lista.",
    "Hacer materiales: Más barato fabrica tú mismo un material cuando sale más barato, Mejor oro/h solo cuando " ..
      "rinde más por hora, Más rápido lo compra todo.",
    "Lista de compras, en los detalles de una receta: llena la lista de Auctionator con los materiales de subasta " ..
      "del lote, menos lo que tienes tú y tus otros personajes, con lo que puedes fabricar desglosado cuando sale " ..
      "más barato. Los detalles dicen entonces los materiales de vendedor, y también se busca el objeto fabricado, para actualizar " ..
      "su precio.",
    "Los detalles de la receta empiezan por las cifras del lote (beneficio, materiales, venta, oro por hora, lo que " ..
      "ganarías si no se vende) y una puntuación de Confianza de 0 a 10 (también una columna Conf.), y siguen con los " ..
      "materiales y si se venderá: un precio sugerido, cuánto tiempo publicarlo, lo que " ..
      "recuperas si no se vende y un aviso cuando un precio es de un día anterior. Con Journalator, tu última venta " ..
      "y devolución y lo que pagaste por cada material. También los materiales fabricados por el camino y cuántas " ..
      "fabricaciones pagan la tarifa de un instructor.",
    "Filtros: De mis personajes (las recetas de tus otros personajes, cada uno añadido al conectarse), " ..
      "Disponibles (lo que puedes aprender ya de un instructor o de una receta a la venta) en lugar de Conocidas + " ..
      "entrenables, y Solo rentables, Solo suben habilidad y Solo fiables. La columna Habilidad dice de dónde viene " ..
      "una receta, con un libro cuando un instructor puede enseñártela ya y una moneda cuando su receta está en la " ..
      "casa de subastas. La ventana guarda sus filtros, su orden y su lote para cada personaje.",
    "Con SkillUp Forever: los niveles y tarifas de instructor y el origen de las recetas que TiboCraftProfit no ha " ..
      "registrado, y /tcp path, que sube Encantamiento y otra profesión a la vez, desencantando tus fabricaciones " ..
      "en cuanto Encantamiento puede. Sin probar en el juego.",
    "La ventana de profesiones muestra cuántas fabricaciones hace Crear todo y cuánto tardan.",
    "Hasta que Auctionator haya escaneado y se hayan leído tus profesiones, la ventana dice qué paso falta. Señala " ..
      "el título de una columna o un desplegable para ver qué significa. Sin probar en el juego.",
    "Ajustes: un panel junto a la ventana, a su derecha, o a su izquierda cuando no hay sitio en la pantalla; sin " ..
      "sitio a ningún lado, la ventana se aparta para él. Ábrelo con Ajustes, arriba en la ventana, /tcp config o " ..
      "un clic derecho en el botón del minimapa. Sus páginas son Filtros (los de la pestaña de la " ..
      "ventana), Precios (Hacer materiales, los límites de Mejor lote, lo que dejan fuera las listas de " ..
      "compras), Venta (los colores de Stock y los " ..
      "precios de AHledger), Diseño (qué columnas y detalles se ven) y General (tooltips, el botón del minimapa, " ..
      "un interruptor para cada addon opcional, y el Aspecto de TiboKit: el tamaño y el tema de todas las " ..
      "ventanas Tibo); señala un ajuste para ver qué hace. Si lo dejas abierto, se vuelve a abrir con la ventana. " ..
      "Sin probar en el juego.",
    "Una línea sobre la lista tiene la búsqueda, qué recetas muestra, la profesión, Lote, Venta y Buscar " ..
      "materiales, en el mismo sitio en todas las pestañas. Los demás filtros de la pestaña (Solo rentables, Solo " ..
      "suben habilidad, Solo fiables, Solo un resultado) están en la página Filtros de " ..
      "Ajustes, que abre el botón Filtros de la línea: su número es cuántos has cambiado, y al señalarlo los nombra. " ..
      "Limpiar, que solo sale cuando has cambiado alguno, devuelve todos los filtros de la pestaña a su estado " ..
      "inicial. El nombre de la receta es la primera columna de la lista, y Coste, Venta y Tiempo empiezan ocultas: " ..
      "las dan los detalles, y Diseño, en Ajustes, las muestra. Sin probar en el juego.",
    "Todas las ventanas Tibo caben en la pantalla y se abren donde las dejaste. /tibo scale 70-150, o Tamaño de " ..
      "ventana en la página General de Ajustes, fija el tamaño al que se dibujan todas; una ventana se encoge más " ..
      "cuando no cabe en la pantalla. Sin probar en el juego.",
    "XP de descanso: /tcp rested abre /tibo rested de TiboKit, la XP de descanso de cada personaje y cuándo está " ..
      "llena, contando tu rango de Well Rested.",
    "El botón del minimapa lo dibuja ahora TiboKit, como los botones de los demás addons Tibo, y conserva su sitio. " ..
      "TiboCraftProfit ya no usa LibDBIcon, así que los recolectores de botones del minimapa ya no lo recogen. El " ..
      "menú de addons del juego, junto al minimapa, también abre la ventana (sin probar en el juego).",
    "Actualizado para la versión 70959 del cliente y sus correcciones de noviembre: las bolsas de sastrería llevan " ..
      "un rollo más, las recetas de campamento se vuelven grises antes y la armadura fabricada que se liga al " ..
      "recogerla se vende a los vendedores por la mitad, más o menos. Los precios de vendedor y los materiales de " ..
      "las recetas que conoces vienen del juego cuando no coinciden con los datos. En WoW Forever cualquier " ..
      "encantador puede desencantar cualquier cosa, así que Para desencantar ya no deja fuera el equipo por encima " ..
      "de tu habilidad, y tres tramos de equipo dan los resultados de desencantamiento propios de Forever.",
    "Auctionator pasa a ser opcional: TiboCraftProfit necesita TiboKit y TiboHub, que lee Auctionator, AHledger " ..
      "y Journalator por él. Sin un addon de precios de subasta sigue listando tus recetas, sin precios, y la " ..
      "ventana dice que hace falta uno. Sin probar en el juego.",
    "/tcp path funciona en un cliente en otro idioma que el inglés: las profesiones de SkillUp Forever se " ..
      "distinguen por su línea de habilidad, no por su nombre. Sin probar en el juego.",
    "Cuando cambian las rutas o las recetas de SkillUp Forever, TiboCraftProfit vuelve a leer sus niveles de " ..
      "instructor y de dónde salen las recetas clásicas, y una ventana de /tcp path abierta se vuelve a dibujar. Sin " ..
      "probar en el juego.",
    "Con Journalator y Auctionator, tu última venta y devolución en los detalles de la receta siguen al momento " ..
      "una venta o una subasta nueva, no un minuto después. Sin probar en el juego.",
    "Tus profesiones se leen también en un cliente en español, así que lo que las necesita funciona ahí: tus " ..
      "recetas, tu habilidad, los niveles de instructor que registra y el filtro Para desencantar, que necesita " ..
      "Encantamiento. Sin probar en el juego.",
    "Tus rangos de Master Chef y Bartering (ventajas de Legacy) se leen del personaje que juegas, ya no se fijan " ..
      "en Ajustes: los objetos extra de Master Chef cuentan en el beneficio de Cocina, y el descuento de Bartering " ..
      "en los precios de vendedor. Sin probar en el juego.",
    "Para revender, un filtro nuevo en la pestaña de fabricación: recetas que un vendedor vende por oro y por las " ..
      "que en la casa de subastas piden al menos 1 de oro más, tras la comisión, vistas allí en los últimos 7 días, " ..
      "con el precio de hoy junto al habitual: la mediana de las ventas de AHledger si las tiene, si no la del precio " ..
      "más bajo de cada día que Auctionator vio. Las recetas cuyos vendedores piden una reputación que tu personaje " ..
      "no tiene se quedan fuera y se cuentan. Selecciona una para ver todos los vendedores que la tienen, con su " ..
      "zona y coordenadas (de QuestieDB, si lo tienes) y lo que tenían cuando abriste su ventana por última vez (si " ..
      "una estaba agotada, lo dice), la reputación que pide y la tuya, lo rápido que se vende (con AHledger) y el " ..
      "depósito que pierde una subasta si no se vende. Ver en el mapa marca al vendedor con la marca de ruta del " ..
      "juego. Una columna En venta se puede activar en Ajustes, General. Sin probar en el juego.",
    "Para revender, con Shortest Path Forever (opcional): cuánto se tarda en llegar a cada vendedor desde donde " ..
      "estás, para ordenar por ello, y una ruta en el orden más rápido por los vendedores de las recetas que marques " ..
      "con clic derecho, o todas a la vez con la marca de encima. Sin probar en el juego.",
    "Un aviso cuando el vendedor que abres vende una receta que merece la pena revender, en mitad de la " ..
      "pantalla y con un sonido, y un borde verde en ella en la ventana del vendedor, con el oro que da. Las demás " ..
      "de las que tiene pocas llevan uno amarillo, con un ? si aún no hay precio de subasta. En Ajustes, " ..
      "General se quita cada cosa y se eligen el beneficio mínimo y el precio de subasta más antiguo para mostrar, " ..
      "avisar o marcar. Sin probar en el juego.",
    "Pasa el ratón por el icono de un objeto, en la lista o en los detalles, para ver su descripción: en " ..
      "Fabricaciones y Desencantar, el objeto que hace la receta. Sin probar en el juego.",
    "Una sola lista de compras en Auctionator, \"TiboCraftProfit\", que se sustituye cada vez, en lugar de una por " ..
      "receta. Ajustes, Precios, Listas de compras creadas (o /tcp lists) borra todas las que creó, también las " ..
      "antiguas, tras preguntar. Las tuyas y las " ..
      "de otros addons se quedan. Sin probar en el juego.",
  },
  ["0.3.4"] = {
    "Coste de fabricación en los tooltips de objetos: cualquier objeto que fabrica una profesión muestra lo que " ..
      "cuesta fabricarlo, con la receta más barata que conoces, o la más barata de todas (marcada \"no conocida\") " ..
      "si no conoces ninguna. Mantén Mayús para ver los materiales y el beneficio de venderlo en la casa de " ..
      "subastas. /tcp tooltip lo desactiva junto con los valores de desencantamiento.",
  },
  ["0.3.3"] = {
    "Dónde aprender recetas: los detalles de la receta dicen ahora dónde cae una receta, qué vendedor la vende o " ..
      "qué misión la da, según la base de datos de recetas de WoW Forever de Zockify.",
    "Unas 250 recetas que Profit solo podía suponer que enseñaban los instructores están ahora confirmadas, la " ..
      "mayoría con la habilidad necesaria para aprenderlas, y las recetas que vienen de botines o misiones ya no " ..
      "aparecen como enseñadas por un instructor.",
    "Actualizado para la versión 70888 del cliente y las correcciones de noviembre: Minor Arcane Elixir e Iron " ..
      "Grenade se venden por menos, Coarse Grinding Stone da subidas de habilidad hasta 90 y Tanning Rack se " ..
      "aprende a 125.",
  },
  ["0.3.2"] = {
    "Actualizado para el lanzamiento de WoW Forever (versión 70790): los niveles y colores de habilidad de las " ..
      "recetas, las herramientas y los objetos coinciden ahora con el juego.",
    "El botón del minimapa usa ahora la biblioteca estándar LibDBIcon, así que los recolectores de botones del " ..
      "minimapa (y el compartimento de addons, donde lo hay) pueden recogerlo como los botones de otros addons. " ..
      "Conserva su sitio en el minimapa.",
  },
  ["0.3.1"] = {
    "Ventas a vendedor: una nueva opción \"Venta\" junto al filtro de profesión. \"Venta: vendedor\" ordena las " ..
      "fabricaciones por lo que paga un vendedor en lugar de la casa de subastas, y \"Venta: mejor\" usa lo que " ..
      "pague más, marcando los precios de vendedor con \"(vendedor)\".",
    "Los materiales que puedes fabricar tú mismo se valoran a su coste de fabricación cuando sale más barato que " ..
      "comprarlos, p. ej. Bolt of Woolen Cloth a partir de Wool Cloth. Los detalles de la receta muestran de qué se " ..
      "fabrican.",
    "Favoritas: señala una receta y haz clic en la estrella a su izquierda (o haz clic derecho en la receta), y " ..
      "luego elige \"Favoritas\" en el filtro para ver solo esas. Las favoritas se guardan por personaje.",
  },
  ["0.3.0"] = {
    "¡Desencantar! Los tooltips de objetos muestran el valor estimado de desencantar armas y armaduras, según los " ..
      "precios de Auctionator de los materiales. Mantén Mayús para ver cada material con su probabilidad y su " ..
      "precio. Desactívalo con /tcp tooltip.",
    "Los encantadores tienen la opción \"Para desencantar\" en el filtro: equipo de la casa de subastas que vale " ..
      "más desencantado de lo que cuesta, según tu último escaneo de Auctionator, sin los objetos por encima de tu " ..
      "habilidad de Encantamiento. Haz clic en un objeto con la casa de subastas abierta para buscarlo.",
    "Nueva columna Desencantar: el beneficio de fabricar un objeto para desencantarlo en lugar de venderlo.",
    "Los detalles de la receta muestran en qué se desencanta el equipo fabricado y dicen cuándo desencantar sale " ..
      "mejor que vender.",
    "TiboCraftProfit registra lo que dan tus desencantamientos. Si uno da algo que no esperaba, te pide que " ..
      "compartas tu /tcp export para corregir los datos. /tcp testdisenchant muestra esa ventana tras tu próximo " ..
      "desencantamiento, para probarla.",
    "La columna Beneficio se ajusta a sus números, lo que deja más sitio a los nombres de las recetas, y su título " ..
      "ya no se mete en el siguiente.",
    "/tcp debug abre una ventana desde la que puedes copiar, e incluye la versión del addon.",
    "Más objetos de vendedor registrados, entre ellos varios peces y recetas. Datos actualizados para la versión " ..
      "70245 del cliente.",
  },
  ["0.2.3"] = {
    "Nuevo filtro \"Conocidas + entrenables\": las recetas que conoces más las que un instructor enseña a tu " ..
      "habilidad, sin las que solo se aprenden de una receta.",
    "Esta ventana: las novedades de cada actualización. Vuelve a abrirla con /tcp changelog.",
    "Niveles de habilidad de instructor para 32 recetas de Herrería y 12 de Minería.",
    "Unos cuantos objetos de vendedor más (Thunder Ale, Rhapsody Malt y algunas recetas) se valoran al precio del " ..
      "vendedor.",
  },
  ["0.2.2"] = {
    "/tcp debug muestra qué funciones del juego puede usar TiboCraftProfit en tu cliente; inclúyelo en los " ..
      "informes de errores.",
    "Datos de recetas y objetos actualizados para la versión 70170 del cliente.",
  },
  ["0.2.1"] = {
    "Niveles de habilidad de instructor para 25 recetas de Sastrería, de los registros de un jugador.",
  },
  ["0.2.0"] = {
    "Desplegables para el filtro y la profesión, con la opción \"Profesiones principales\".",
    "La ventana se abre en Solo conocidas, con la columna Beneficio primero.",
    "La columna Habilidad muestra si una receta viene de un instructor, de una receta o de los dos.",
    "Los precios usan iconos de oro, plata y cobre.",
  },
}

local window

local function Text(entries)
  local lines = {}
  for _, entry in ipairs(entries) do
    if #lines > 0 then table.insert(lines, " ") end
    table.insert(lines, string.format(L["|cffffd100Version %s|r"], entry[1]))
    local notes = ns.Spanish and ns.ChangelogSpanish[entry[1]] or entry[2]
    for _, change in ipairs(notes) do table.insert(lines, "- " .. change) end
  end
  return table.concat(lines, "\n")
end

local function Create()
  local f = ns.Window("TiboCraftProfitChangelogWindow", 420, 300 + ns.BAND_HEIGHT - 26,
    L["TiboCraftProfit: what's new"], "DIALOG")
  local scroll = TiboKit.Scroll(f, 60)
  scroll:SetPoint("TOPLEFT", 14, -(ns.BAND_HEIGHT + 6))
  scroll:SetPoint("BOTTOMRIGHT", -24, 44)
  scroll.content:SetWidth(370)
  f.text = TiboKit.Text(scroll.content, "GameFontHighlight")
  f.text:SetPoint("TOPLEFT")
  f.text:SetWidth(370)
  f.text:SetJustifyH("LEFT")
  f.text:SetSpacing(3)
  f.scroll = scroll

  local close = TiboKit.FlatButton(f, 100, L["Got it"], function() f:Hide() end, "primary")
  close:SetHeight(22)
  close:SetPoint("BOTTOM", 0, 14)
  window = f
end

-- Show the given entries (default: all of them).
function ns.ShowChangelog(entries)
  if not window then Create() end
  window.text:SetText(Text(entries or ns.Changelog))
  window.scroll:Fit(window.text:GetStringHeight() + 4)
  window:Show()
  TiboCraftProfitDB.changelogSeen = ns.Changelog[1][1]
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
  local seen = TiboCraftProfitDB.changelogSeen
  if ns.FreshInstall then
    TiboCraftProfitDB.changelogSeen = ns.Changelog[1][1]
    return
  end
  -- Entries newer than the last one shown; players from before the popup existed get the newest.
  local unseen = {}
  for _, entry in ipairs(ns.Changelog) do
    if entry[1] == seen then break end
    table.insert(unseen, entry)
  end
  if not seen then unseen = { ns.Changelog[1] } end
  if #unseen > 0 then
    C_Timer.After(3, function() ns.ShowChangelog(unseen) end) -- after the login screen settles
  end
end)
