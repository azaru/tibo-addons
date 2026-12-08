local addonName, ns = ...

-- "What's new" popup, shown once after an update. Add an entry at the top for each release, and its Spanish to
-- ns.ChangelogSpanish: [version] = { note, ... }, a note for each English one, in the same order. A note is too long
-- to be its own key in Locale.lua, so a version's Spanish is kept whole, beside it; a client in Spanish (ns.Spanish)
-- reads it, and the English where a version has none.
-- TiboCraftProfitDB.changelogSeen is the newest version the player has been shown; a fresh install
-- skips the popup and just records it.
local L = ns.L

ns.Changelog = {
  { "0.3.5", {
    "Profit is now called TiboCraftProfit. Its commands are /tcp and /tibocraftprofit; /prof and /profit no " ..
      "longer work. The Auctionator shopping lists it makes are now named \"TiboCraftProfit: <recipe>\". " ..
      "Profit's saved data (favorites, settings, recordings) is only read once copied to the new name, which " ..
      "tools/migrate-saved-variables.sh in the source repository does with the game closed; otherwise " ..
      "TiboCraftProfit starts afresh: open each profession window once again.",
    "TiboCraftProfit now needs TiboKit, which draws the windows of every Tibo addon: install it. Every " ..
      "TiboCraftProfit window has its look (not tested in game).",
    "Upgrades tab, with Forever Leveling BiS: every way to upgrade each of your characters' gear, bought on the " ..
      "auction house today or crafted by one of your characters, with its gain, its gain as a share of what it " ..
      "replaces, and its gain per gold. Each character is scored when it logs in. Filters for the character, " ..
      "the slot, the most gold, recipes you can learn now, the best per slot, the cheaper way and lighter armor. " ..
      "An item with random suffixes gets a row for each suffix, with its own gain and price.",
    "Disenchant tab: every craft priced as if you disenchanted it and sold the materials (Sell: AH, or Safe " ..
      "with AHledger), in place of the Crafts tab's Disenchant column. Its Enchanting column says whether the " ..
      "item binds on pickup or on equip, in green when one of your characters can disenchant it. One result " ..
      "only keeps the crafts that always give the same material. Disenchant from AH lists what each item " ..
      "gives, in green what your SkillUp Forever Enchanting route still needs. Not tested in game.",
    "Flow tab: what each sale really made, first in, first out. TiboCraftProfit logs your crafts and " ..
      "disenchants, and Journalator your purchases and sales, so materials bought, crafted, mailed to an " ..
      "enchanter, disenchanted and sold as dust show the profit of the whole chain. Not tested in game.",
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
      "Vendor materials go to chat, and the crafted item is searched too, to refresh its price.",
    "Recipe details open with the batch's profit, then whether it will sell: a Confidence score from 0 to 10 " ..
      "(also a Conf column), a suggested price, how long to post for, what you get back if it doesn't sell, " ..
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
      "are Prices (Best batch's limits, your Master Chef and Bartering ranks, what shopping lists leave out), " ..
      "Selling (AHledger's Stock colors and prices), Layout (which columns and details show) and General " ..
      "(tooltips, the minimap button, a switch for each optional addon, and TiboKit's Look: the size and theme " ..
      "of every Tibo window); point at a setting for what it does. Left open, it opens again with the window. " ..
      "Not tested in game.",
    "Every filter is on the card above the list: what it lists on one line, how it's priced (Sell, Batch, Scan " ..
      "materials) on the next. Advanced opens a line for the rarely changed ones (Craft materials, Confident " ..
      "only, One result only; Max gold, Best per slot and Any armor type on Upgrades), its number how many of " ..
      "them narrow the list. Filters, at the top, folds the card away, the window shorter, with a blue dot while " ..
      "a filter narrows it. Reset, shown only then, sets them all back, folded or not. The window keeps both as " ..
      "you left them. Not tested in game.",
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
    "Profit pasa a llamarse TiboCraftProfit. Sus comandos son /tcp y /tibocraftprofit; /prof y /profit ya no " ..
      "funcionan. Las listas de compras de Auctionator que crea se llaman ahora \"TiboCraftProfit: <receta>\". " ..
      "Los datos guardados de Profit (favoritas, ajustes, registros) solo se leen una vez copiados al nombre " ..
      "nuevo, lo que hace tools/migrate-saved-variables.sh del repositorio de código con el juego cerrado; si no, " ..
      "TiboCraftProfit empieza de cero: vuelve a abrir cada ventana de profesión.",
    "TiboCraftProfit necesita ahora TiboKit, que dibuja las ventanas de todos los addons Tibo: instálalo. Todas " ..
      "las ventanas de TiboCraftProfit tienen su aspecto (sin probar en el juego).",
    "Pestaña Mejoras, con Forever Leveling BiS: cada forma de mejorar el equipo de tus personajes, comprándolo hoy " ..
      "en la casa de subastas o fabricándolo uno de tus personajes, con su ganancia, su ganancia respecto a lo que " ..
      "sustituye y su ganancia por oro. Cada personaje se puntúa al conectarse. Filtros por personaje, ranura, oro " ..
      "máximo, recetas que puedes aprender ya, la mejor por ranura, la forma más barata y armadura más ligera. Un " ..
      "objeto con sufijos aleatorios tiene una fila por sufijo, con su propia ganancia y su precio.",
    "Pestaña Desencantar: cada fabricación valorada como si la desencantaras y vendieras los materiales (Venta: " ..
      "subasta, o segura con AHledger), en lugar de la columna Desencantar de la pestaña Fabricar. Su columna " ..
      "Encantamiento dice si el objeto se liga al recogerlo o al equiparlo, en verde cuando uno de tus personajes " ..
      "puede desencantarlo. Solo un resultado deja solo las fabricaciones que siempre dan el mismo material. Para " ..
      "desencantar muestra lo que da cada objeto, en verde lo que aún necesita tu ruta de Encantamiento de SkillUp " ..
      "Forever. Sin probar en el juego.",
    "Pestaña Flujo: lo que ganó de verdad cada venta, por orden de llegada: lo primero que entra es lo primero que " ..
      "sale. TiboCraftProfit registra tus fabricaciones y desencantamientos, y Journalator tus compras y ventas, " ..
      "así que los materiales comprados, fabricados, enviados por correo a un encantador, desencantados y vendidos " ..
      "como polvo muestran el beneficio de toda la cadena. Sin probar en el juego.",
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
    "Fabricar materiales: Más barato fabrica tú mismo un material cuando sale más barato, Mejor oro/h solo cuando " ..
      "rinde más por hora, Más rápido lo compra todo.",
    "Lista de compras, en los detalles de una receta: llena la lista de Auctionator con los materiales de subasta " ..
      "del lote, menos lo que tienes tú y tus otros personajes, con lo que puedes fabricar desglosado cuando sale " ..
      "más barato. Los materiales de vendedor van al chat, y también se busca el objeto fabricado, para actualizar " ..
      "su precio.",
    "Los detalles de la receta empiezan por el beneficio del lote y luego si se venderá: una puntuación de " ..
      "Confianza de 0 a 10 (también una columna Conf.), un precio sugerido, cuánto tiempo publicarlo, lo que " ..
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
      "un clic derecho en el botón del minimapa. Sus páginas son Precios (los límites de Mejor lote, tus rangos de " ..
      "Master Chef y Bartering, lo que dejan fuera las listas de compras), Venta (los colores de Stock y los " ..
      "precios de AHledger), Diseño (qué columnas y detalles se ven) y General (tooltips, el botón del minimapa, " ..
      "un interruptor para cada addon opcional, y el Aspecto de TiboKit: el tamaño y el tema de todas las " ..
      "ventanas Tibo); señala un ajuste para ver qué hace. Si lo dejas abierto, se vuelve a abrir con la ventana. " ..
      "Sin probar en el juego.",
    "Todos los filtros están en la tarjeta encima de la lista: lo que lista en una línea, cómo se valora (Venta, " ..
      "Lote, Buscar materiales) en la siguiente. Avanzado abre una línea para los que casi no se cambian (Fabricar " ..
      "materiales, Solo fiables, Solo un resultado; Oro máx., Mejor por ranura y Cualquier armadura en Mejoras), " ..
      "con su número los que acotan la lista. Filtros, arriba, pliega la tarjeta y acorta la ventana, con " ..
      "un punto azul mientras un filtro acota la lista. Limpiar, que solo sale entonces, los devuelve todos a su " ..
      "estado inicial, plegados o no. La ventana guarda las dos cosas como las dejaste. Sin probar en el juego.",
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
    C_Timer.After(3, function()
      print(L["TiboCraftProfit: type /tcp or click the coin on the minimap. The window says how to start."])
    end)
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
