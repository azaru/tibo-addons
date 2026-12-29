local addonName, ns = ...

-- The texts players read: English as written in the code, where the English sentence is its own key, and Spanish
-- when the language of the Tibo addons (TiboKit.Language: the player's choice, else the client's) is esES or esMX
-- (one table for both: ns.Spanish, which the dates and the "what's new" notes follow too); L[key] is the key itself
-- when there is no Spanish. What varies goes in %s and %d, in the same order in both languages. Not translated:
-- slash commands, saved values, /tcp debug and the export string. Profession names stay English in the data and
-- wherever they are compared: ns.ProfessionText (Core.lua) shows them; the client's names, in its own language, are
-- read by ns.Profession, not through L. The "what's new" notes keep their Spanish in Changelog.lua.
-- The client's own Spanish words (professions, Auctionator's options) are from the installed addons' Spanish
-- locales, not seen in game.
-- License: GPL-3.0-or-later.
local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

local locale = TiboKit.Language()
ns.Spanish = locale == "esES" or locale == "esMX"
-- A day as the player's language writes it (date's format): "Dec 08", "08/12". The game's month names are English.
ns.DAY_FORMAT = ns.Spanish and "%d/%m" or "%b %d"

if ns.Spanish then
  -- Core.lua (ns.Adapters.Pace)
  L["Prices from %s"] = "Precios de %s"

  -- Changelog.lua
  L["|cffffd100Version %s|r"] = "|cffffd100Versión %s|r"
  L["TiboCraftProfit: what's new"] = "TiboCraftProfit: novedades"
  L["Got it"] = "Entendido"

  -- Core.lua
  L["Alchemy"] = "Alquimia"
  L["Blacksmithing"] = "Herrería"
  L["Cooking"] = "Cocina"
  L["Enchanting"] = "Encantamiento"
  L["Engineering"] = "Ingeniería"
  L["First Aid"] = "Primeros auxilios"
  L["Fishing"] = "Pesca"
  L["Herbalism"] = "Herboristería"
  L["Poisons"] = "Venenos"
  L["Skinning"] = "Desuello"
  L["Leatherworking"] = "Peletería"
  L["Mining"] = "Minería"
  L["Tailoring"] = "Sastrería"
  L["Stock, usual price, Sell: Safe, how fast the suggested price sells, and the usual price in the Resell view"] =
    "Stock, precio habitual, Venta: segura, lo rápido que se vende el precio sugerido, y el precio habitual en la " ..
    "vista Reventa"
  L["Your last sale and return, what you paid for materials, the suggested price's cap, and the Flow view's " ..
    "purchases and sales"] =
    "Tu última venta y devolución, lo que pagaste por los materiales, el tope del precio sugerido y las compras y " ..
    "ventas de la vista Flujo"
  L["Trainer levels and fees TiboCraftProfit hasn't recorded, where classic patterns come from, and /tcp path"] =
    "Niveles y precios de instructor que TiboCraftProfit no ha registrado, de dónde salen las recetas clásicas, y " ..
    "/tcp path"
  L["sells fast"] = "se vende rápido"
  L["sells steadily"] = "se vende a buen ritmo"
  L["sells slowly"] = "se vende despacio"
  L["barely sells"] = "apenas se vende"
  L["Usual price"] = "Precio habitual"
  L["its usual price"] = "su precio habitual"
  L["Lower of 7 and 30 days"] = "Menor de 7 y 30 días"
  L["the lower of its 7 and 30 day medians"] = "la menor de sus medianas de 7 y 30 días"
  L["Lowest in 30 days"] = "Mínimo en 30 días"
  L["its lowest price in 30 days"] = "su precio mínimo en 30 días"
  L["%d min"] = "%d min"
  L["%d h"] = "%d h"
  L["%d day"] = "%d día"
  L["%d days"] = "%d días"
  L["Cheapest"] = "Más barato"
  L["Best gold/h"] = "Mejor oro/h"
  L["Fastest"] = "Más rápido"
  L["no price"] = "sin precio"
  L["|cffff4040Only %d %s listed in your last scan; this needs %d.|r"] =
    "|cffff4040Solo %d %s en venta en tu último escaneo; esto necesita %d.|r"
  L["%s list \"%s\" for %d craft of %s: %s"] =
    "Lista de %s \"%s\" para %d fabricación de %s: %s"
  L["%s list \"%s\" for %d crafts of %s: %s"] =
    "Lista de %s \"%s\" para %d fabricaciones de %s: %s"
  L["%s needs nothing from the auction house."] =
    "%s no necesita nada de la casa de subastas."
  L["The list also searches %s and what it disenchants into (%s), to refresh their " ..
    "prices."] =
    "La lista también busca %s y lo que da al desencantarlo (%s), para actualizar sus " ..
    "precios."
  L["The list also searches %s, to refresh its price."] =
    "La lista también busca %s, para actualizar su precio."
  L["From vendors: %s"] = "De vendedores: %s"
  L["You already have: %s"] = "Ya tienes: %s"
  L["unknown"] = "desconocida"
  L["Click the item with the auction house open to search for it."] =
    "Haz clic en el objeto con la casa de subastas abierta para buscarlo."
  L["Skill to disenchant"] = "Habilidad necesaria"
  L["Disenchants into"] = "Al desencantarlo da"
  L["Value after the cut"] = "Valor neto"
  L["red"] = "rojo"
  L["orange"] = "naranja"
  L["yellow"] = "amarillo"
  L["green"] = "verde"
  L["grey"] = "gris"
  L["expired"] = "caducada"
  L["cancelled"] = "cancelada"
  L["Vendor"] = "Vendedor"
  L["Drop:"] = "Botín:"
  L["World drop"] = "Botín del mundo"
  L["Random drop"] = "Botín aleatorio"
  L["Quest:"] = "Misión:"
  L[" (other faction)"] = " (otra facción)"
  L["nothing buys it"] = "nadie lo compra"
  L["no profit at these prices"] = "sin beneficio a estos precios"
  L["a vendor buys it"] = "lo compra un vendedor"
  L["no sales data"] = "sin datos de ventas"
  L["a guess, sales data needs %s"] = "una estimación, los datos de ventas necesitan %s"
  L["price from %s"] = "precio de %s"
  L["price from %s, with no date"] = "precio de %s, sin fecha"
  L["%s's bundled data"] = "los datos que trae %s"
  L["%s and %s"] = "%s y %s"
  L["yesterday"] = "ayer"
  L["%s days ago"] = "hace %s días"
  L["price %d%% over the usual"] = "precio un %d%% por encima del habitual"
  L["price falling (7 days %d%% under 30)"] = "precio bajando (7 días un %d%% por debajo de 30)"
  L["%s, from %s's bundled data"] = "%s, según los datos que trae %s"
  L["%s: %s, %d%% of auctions sell (region)"] = "%s: %s, el %d%% de las subastas se venden (región)"
  L["%s: %d%% of auctions sell, but hardly any a day (region)"] =
    "%s: se vende el %d%% de las subastas, pero casi ninguna al día (región)"
  L["%s: %s, about %s a day sell per auction house (region)"] =
    "%s: %s, se venden unas %s al día por casa de subastas (región)"
  L["a guess: %s"] = "una estimación: %s"
  L["%d sources agree"] = "%d fuentes coinciden"
  L["the sources disagree, so the lowest counts"] = "las fuentes no coinciden, así que cuenta la más baja"
  L["learning it costs %s (%d crafts to pay back)"] = "aprenderla cuesta %s (%d fabricaciones para recuperarlo)"
  L["never seen on the auction house by %s"] = "%s nunca lo ha visto en la casa de subastas"
  L["seen today"] = "visto hoy"
  L["seen yesterday"] = "visto ayer"
  L["seen %d days ago"] = "visto hace %d días"
  L["in the last full scan, %s ago"] = "en el último escaneo completo, hace %s"
  L["not in the last full scan, %s ago"] = "no estaba en el último escaneo completo, hace %s"
  L["auction %s"] = "subasta %s"
  L["date unknown"] = "fecha desconocida"
  L["|cffa0a0a0Auction prices from %s, which %s has none for: %s.|r"] =
    "|cffa0a0a0Precios de subasta de %s, para los que %s no tiene ninguno: %s.|r"
  L["Confidence"] = "Confianza"
  L["Cost per craft, now and at your purchase prices"] = "Coste por fabricación, ahora y a tus precios de compra"
  L["Profit"] = "Beneficio"
  L["Gold per hour"] = "Oro por hora"
  L["What it sells for"] = "Por cuánto se vende"
  L["If it doesn't sell"] = "Si no se vende"
  L["Suggested price"] = "Precio sugerido"
  L["Sales pace: how fast it sells, how long it would take"] = "Ritmo de venta: lo rápido que se vende, cuánto tardaría"
  L["How long to post for"] = "Cuánto tiempo publicarlo"
  L["Your last sale and return"] = "Tu última venta y devolución"
  L["Materials"] = "Materiales"
  L["What made materials take"] = "Lo que llevan los materiales fabricados"
  L["Your purchase prices against today's"] = "Tus precios de compra frente a los de hoy"
  L["Notes: auctions seen, what you hold"] = "Notas: subastas vistas, lo que tienes"
  L["Batch sizes: where materials get dearer, the best size"] =
    "Tamaños de lote: dónde se encarecen los materiales, el mejor tamaño"
  L["Disenchant"] = "Desencantar"
  L["Learn"] = "Aprender"
  L["Sell: the price to list at, how fast it sells, how long to post"] =
    "Vender: el precio al que ponerla, lo rápido que se vende, cuánto tiempo publicarla"
  L["More detail"] = "Más detalle"
  L["%d craft"] = "%d fabricación"
  L["%d crafts"] = "%d fabricaciones"
  L["Craft it"] = "Fabrícala"
  L["With care"] = "Con cuidado"
  L["Don't craft it"] = "No la fabriques"
  L["Unknown if it sells"] = "No se sabe si se vende"
  L["Confidence: %s%s"] = "Confianza: %s%s"
  L["Profit unknown"] = "Beneficio desconocido"
  L["Gold per hour over %s: crafting the batch and the materials you make for it, %d s to start each recipe%s."] =
    "Oro por hora en %s: fabricar el lote y los materiales que haces para él, %d s para empezar cada receta%s."
  L[", and disenchanting what it makes"] = ", y desencantar lo que da"
  L["Gold per hour unknown: the game gave no cast time"] =
    "Oro por hora desconocido: el juego no dio el tiempo de lanzamiento"
  L["No gold per hour: its cooldown, not the time to craft it, is what limits it"] =
    "Sin oro por hora: lo que la limita es su tiempo de reutilización, no el tiempo de fabricarla"
  L["|cffff8000Cooldown|r: it can be made once every %s"] =
    "|cffff8000Tiempo de reutilización|r: se puede hacer una vez cada %s"
  L["|cffff8000Cooldown|r: it can be made once every %s, shared with the other recipes of its group"] =
    "|cffff8000Tiempo de reutilización|r: se puede hacer una vez cada %s, compartido con las otras recetas de su grupo"
  L["%s pays more for the same cooldown: %s a day, against %s"] =
    "%s rinde más con el mismo tiempo de reutilización: %s al día, frente a %s"
  L["Of the %d recipes you know that share it, this one pays the most: %s a day"] =
    "De las %d recetas que conoces que lo comparten, esta es la que más rinde: %s al día"
  L["Cooldown: %s"] = "Tiempo de reutilización: %s"
  L["Ready."] = "Listo."
  L["Not ready: %s left."] = "No está listo: quedan %s."
  L["Open your %s window once to see if it's ready."] = "Abre una vez tu ventana de %s para ver si está listo."
  L["%s is made with %s, once every %s."] = "%s se hace con %s, una vez cada %s."
  L["Needs a cooldown"] = "Necesita un tiempo de reutilización"
  L["|cffff8000Needs a cooldown|r: %s"] = "|cffff8000Necesita un tiempo de reutilización|r: %s"
  L["Counted without that cooldown until it's ready; then, the profit is %s"] =
    "Contado sin ese tiempo de reutilización hasta que esté listo; entonces, el beneficio es %s"
  L["Its figures don't count on it until it's ready."] = "Sus cifras no cuentan con él hasta que esté listo."
  L["Without that cooldown, the profit is %s"] = "Sin ese tiempo de reutilización, el beneficio es %s"
  L["Shared with %d other recipes: making any of them starts it for all."] =
    "Compartido con otras %d recetas: hacer cualquiera de ellas lo inicia para todas."
  L["1 / %s"] = "1 / %s"
  L["A recipe with a cooldown shows how often it can be made instead: 1 / 23 h, once every 23 hours."] =
    "Una receta con tiempo de reutilización muestra en su lugar cada cuánto se puede hacer: 1 / 23 h, una vez cada " ..
    "23 horas."
  L["Sell"] = "Vender"
  L["List at"] = "Ponla a"
  L["vendor it"] = "véndela a un vendedor"
  L["Suggested: vendor it. Listed at %s each, you'd get less than vendors pay."] =
    "Sugerido: véndela a un vendedor. Puesta a %s c/u, sacarías menos de lo que pagan los vendedores."
  L["You get"] = "Recibes"
  L["Sell counts no auction sale: the price to list at is to list it anyway."] =
    "Venta no cuenta ninguna venta en subasta: el precio al que ponerla es para publicarla de todos modos."
  L["The price to list at: %s%s"] = "El precio al que ponerla: %s%s"
  L["(AH, after the cut)"] = "(subasta, tras la comisión)"
  L["Sells for %s each."] = "Se vende por %s c/u."
  L["Disenchanted, its materials %s"] = "Desencantado, sus materiales %s"
  L["Batch sells for"] = "Ingresos del lote"
  L["Sales pace"] = "Ritmo de venta"
  L["~%s a day"] = "~%s al día"
  L["%d listed"] = "%d en venta"
  L["Would sell in"] = "Se vendería en"
  L["never"] = "nunca"
  L[", counting yours"] = ", contando el tuyo"
  L[", counting your %d"] = ", contando los %d tuyos"
  L["At that pace it %s%s."] = "A ese ritmo, %s%s."
  L["%d listed + %d yours, and none sell"] = "%d en venta + %d tuyos, y no se vende ninguno"
  L["(%d listed + %d yours) / %s sold a day = %.1f days"] = "(%d en venta + %d tuyos) / %s ventas al día = %.1f días"
  L["Listed: from %s."] = "En venta: según %s."
  L["Listed: the total the auction house gave, %s ago."] = "En venta: el total que dio la subasta, hace %s."
  L["Listed: from your last full scan, %s ago; it may lack some. Search for the item to count them all."] =
    "En venta: según tu último escaneo completo, hace %s; pueden faltar. Busca el objeto para contarlos todos."
  L["Sold: %s a day gone from this auction house (%s) x %.1f%% of auctions that sell over the region (%s) = %s."] =
    "Ventas: %s al día desaparecen de esta subasta (%s) x %.1f%% de anuncios que se venden en la región (%s) = %s."
  L["? They don't agree: by the region's sales, about %s a day would sell here. The lower counts."] =
    "? No cuadran: según las ventas de la región, aquí se venderían unos %s al día. Cuenta la cifra más baja."
  L["? Only %s says: %s a day gone, cancelled and expired ones too, so fewer sell."] =
    "? Solo lo dice %s: %s al día desaparecen, también cancelados y caducados, así que se venden menos."
  L["By the region's sales alone, about %s a day would sell here."] =
    "Solo por las ventas de la región, aquí se venderían unos %s al día."
  L["Post for"] = "Publica por"
  L["24 h · no deposit"] = "24 h · sin depósito"
  L["No deposit to lose when posting it: vendors don't buy it."] =
    "Sin depósito que perder al publicarla: los vendedores no la compran."
  L["%d h · %s"] = "%d h · %s"
  L["%d h · deposit %s"] = "%d h · depósito %s"
  L["Posted now, it runs until tomorrow %02d:%02d, through the evening (%02d:00-%02d:00 realm time)."] =
    "Publicada ahora, dura hasta mañana a las %02d:%02d, cubriendo la noche (%02d:00-%02d:00 hora del reino)."
  L["Posted now, it runs until %02d:%02d, through the evening (%02d:00-%02d:00 realm time)."] =
    "Publicada ahora, dura hasta las %02d:%02d, cubriendo la noche (%02d:00-%02d:00 hora del reino)."
  L["Or wait until %02d:00 and post for 2 h: deposit %s."] = "O espera a las %02d:00 y publícala por 2 h: depósito %s."
  L["post fewer"] = "publica menos"
  L["No duration is likely to sell all of it: post fewer, or vendor it (24 h deposit: %s)."] =
    "Ninguna duración parece venderlo todo: publica menos, o véndela a un vendedor (depósito de 24 h: %s)."
  L["(median, %d days)"] = "(mediana, %d días)"
  L["%s to %s"] = "de %s a %s"
  L["|cffff4040%s's price %s is %d%% above the usual: it may not sell at that.|r"] =
    "|cffff4040El precio de %s, %s, está un %d%% por encima del habitual: puede que no se venda a ese precio.|r"
  L["|cffff4040%s, which it disenchants into, is at %s, %d%% above the usual, %s: it may not sell at that. A job counts " ..
    "it at the usual one.|r"] = "|cffff4040%s, lo que da al desencantarlo, está a %s, un %d%% por encima del habitual, " ..
    "%s: puede que no se venda a ese precio. Un encargo lo cuenta al habitual.|r"
  L["Counted at the usual price, as today's is %d%% above it: %s in all."] =
    "Contado al precio habitual, porque el de hoy está un %d%% por encima: %s en total."
  L["Today's price, %s, is %d%% above the usual, so it isn't counted: the profit here is at the usual one, %s."] =
    "El precio de hoy, %s, está un %d%% por encima del habitual, así que no se cuenta: el beneficio de aquí es al habitual, %s."
  L["Price, last 30 days"] = "Precio, últimos 30 días"
  L["Vendors pay"] = "Un vendedor paga"
  L["nothing"] = "nada"
  L["Auction, after the cut"] = "Subasta, tras la comisión"
  L["The auction house pays more than vendors."] = "La casa de subastas paga más que los vendedores."
  L[", and lose the deposit"] = ", y pierdes el depósito"
  L["Your last sale"] = "Tu última venta"
  L["%s · %s ago"] = "%s · hace %s"
  L["Your last return"] = "Tu última devolución"
  L["%s · %s %s ago"] = "%s · %s hace %s"
  L["auction"] = "subasta"
  L["%s: you bought %d in 90 days, the latest at %s each, %s ago"] =
    "%s: compraste %d en 90 días, la última compra a %s c/u, hace %s"
  L["Timing"] = "Momento"
  L["Timing: whether today is a good time to buy, make or sell"] = "Momento: si hoy es buen día para comprar, fabricar o vender"
  L["Good day: materials are cheap and it sells dear"] = "Buen día: materiales baratos y se vende caro"
  L["Better wait: its materials are dear"] = "Mejor espera: los materiales están caros"
  L["Good day to make it: its materials cost %d%% less than in the last %d days and it sells for %d%% more. On days " ..
    "like this, making it left more than waiting a few days %d%% of the times."] = "Buen día para fabricarla: sus materiales " ..
    "cuestan un %d%% menos que en los últimos %d días y se vende un %d%% más cara. En días así, fabricarla dejó más que esperar " ..
    "unos días el %d%% de las veces."
  L["Better wait to make it: its materials cost %d%% more than in the last %d days. On days like this, waiting a few " ..
    "days left more %d%% of the times."] = "Mejor espera para fabricarla: sus materiales cuestan un %d%% más que en los últimos " ..
    "%d días. En días así, esperar unos días dejó más el %d%% de las veces."
  L["%d%% under its price of the last %d days"] = "un %d%% por debajo de su precio de los últimos %d días"
  L["%d%% over its price of the last %d days"] = "un %d%% por encima de su precio de los últimos %d días"
  L["it rose in the days after %d%% of the times"] = "en los días siguientes subió el %d%% de las veces"
  L["it fell in the days after %d%% of the times"] = "en los días siguientes bajó el %d%% de las veces"
  L["Buy"] = "Comprar"
  L["fair time to sell"] = "momento aceptable para vender"
  L["good time to sell"] = "buen momento para vender"
  L["best time to sell"] = "el mejor momento para vender"
  L["good time to buy"] = "buen momento para comprar"
  L["If you can wait, list at"] = "Si puedes esperar, ponla a"
  L["%d%% over today's: its price came to that within %d days %d%% of the times, and %d%% it was lower than today's by " ..
    "then. List only a part of it."] = "Un %d%% más que hoy: su precio llegó ahí en %d días el %d%% de las veces, y el %d%% " ..
    "estaba entonces más bajo que hoy. Pon solo una parte."
  L["low now: wait if you can"] = "bajo ahora: espera si puedes"
  L["somewhat dear now"] = "algo caro ahora"
  L["dear now: wait if you can"] = "caro ahora: espera si puedes"
  L["very dear now: wait if you can"] = "muy caro ahora: espera si puedes"
  L["price as usual"] = "precio normal"
  L["not enough data"] = "sin datos suficientes"
  L["Timing needs the item's price seen today and on %d days before, %d sold a day and a price of %s or more."] =
    "El momento necesita ver el precio del objeto hoy y en %d días anteriores, que se vendan %d al día y que cueste %s o más."
  L["you paid %s on average"] = "pagaste %s de media"
  L["%s dearer today"] = "hoy un %s más caro"
  L["%s cheaper today"] = "hoy un %s más barato"
  L["Materials you bought"] = "Materiales que compraste"
  L["at what you paid on average: %s"] = "a lo que pagaste de media: %s"
  L["have %d"] = "tienes %d"
  L["The rest, bought: its recipe's cooldown lets it be made once."] =
    "El resto, comprado: el tiempo de reutilización de su receta deja hacerlo una vez."
  L["Materials, %d craft"] = "Materiales, %d fabricación"
  L["Materials, %d crafts"] = "Materiales, %d fabricaciones"
  L["The shopping list leaves out what you have: %s."] = "La lista de compras deja fuera lo que tienes: %s."
  L["Per craft"] = "Por fabricación"
  L["At your purchase prices"] = "A tus precios de compra"
  L["At your purchase prices: %s at your average auction house price over 90 days, the other materials at " ..
    "today's prices."] =
    "A tus precios de compra: %s a tu precio medio en la casa de subastas en 90 días, los demás materiales a " ..
    "precios de hoy."
  L["Best size"] = "Mejor tamaño"
  L["|cffa0a0a0none|r"] = "|cffa0a0a0ninguno|r"
  L["none makes a profit"] = "ninguno da beneficio"
  L["worth buying up to %d craft"] = "vale comprar hasta %d fabricación"
  L["worth buying up to %d crafts"] = "vale comprar hasta %d fabricaciones"
  L["Batch: what each craft costs as the cheaper auctions run out, and the batch's profit up to there."] =
    "Lote: lo que cuesta cada fabricación a medida que se acaban las subastas baratas, y el beneficio del lote " ..
    "hasta ahí."
  L["How many will sell isn't known (%s): the best size is only how far the materials are worth buying."] =
    "No se sabe cuántas se venderán (%s): el mejor tamaño solo dice hasta dónde vale la pena comprar los materiales."
  L["And %d more batch sizes."] = "Y %d tamaños de lote más."
  L["From %s: %s goes from %s to %s."] = "Desde %s: %s pasa de %s a %s."
  L["%s each, more than it sells for"] = "%s c/u, más de lo que se vende"
  L["%s each · profit %s"] = "%s c/u · beneficio %s"
  L["Sell: Safe counts it at %s"] = "Venta: segura lo cuenta a %s"
  L["Sell: Safe counts it at %s, the vendor's price: another source says it doesn't sell."] =
    "Venta: segura lo cuenta a %s, el precio del vendedor: otra fuente dice que no se vende."
  L["Sell: Safe counts it at %s, the vendor's price: it doesn't sell fast."] =
    "Venta: segura lo cuenta a %s, el precio del vendedor: no se vende rápido."
  L["Sell: Safe counts it at nothing: another source says it doesn't sell, and no vendor buys it."] =
    "Venta: segura no lo cuenta: otra fuente dice que no se vende, y ningún vendedor lo compra."
  L["Sell: Safe counts it at nothing: it doesn't sell fast, and no vendor buys it."] =
    "Venta: segura no lo cuenta: no se vende rápido, y ningún vendedor lo compra."
  L["Value, after the cut"] = "Valor, tras la comisión"
  L["Disenchant profit"] = "Beneficio al desencantar"
  L["better than selling"] = "mejor que venderlo"
  L["Needs Enchanting %d"] = "Necesita Encantamiento %d"
  L["%s can"] = "%s puede"
  L["nobody yet"] = "nadie aún"
  L["Who disenchants it: %s%s"] = "Quién lo desencanta: %s%s"
  L["Known by"] = "La conoce"
  L["this character"] = "este personaje"
  L["Skill points"] = "Puntos de habilidad"
  L["yellow from %s, grey from %s"] = "amarillo desde %s, gris desde %s"
  L["At their skill, %d"] = "Con su habilidad, %d"
  L["At your skill, %d"] = "Con tu habilidad, %d"
  L["Trainer"] = "Instructor"
  L["level unknown"] = "nivel desconocido"
  L["skill %d"] = "habilidad %d"
  L["(%d more)"] = "(faltan %d)"
  L["Trainer: visit one to record the skill it teaches it at."] =
    "Instructor: visita uno para registrar con qué habilidad la enseña."
  L["Training"] = "Entrenamiento"
  L["Paid back after"] = "Se recupera tras"
  L["not at these prices"] = "no a estos precios"
  L["Training: %s's fee, before discounts."] = "Entrenamiento: la tarifa de %s, sin descuentos."
  L["|cffa0a0a0(where from %s)|r"] = "|cffa0a0a0(origen según %s)|r"
  L["|cffff4040Data issue: %s|r"] = "|cffff4040Problema en los datos: %s|r"
  L["Profit, %d craft"] = "Beneficio, lote de %d"
  L["Profit, %d crafts"] = "Beneficio, lote de %d"
  L["|cffff4040Profit unknown|r: %s"] = "|cffff4040Beneficio desconocido|r: %s"
  L["a material has no price"] = "un material no tiene precio"
  L["a material it disenchants into has no price"] = "un material que da al desencantarlo no tiene precio"
  L["vendors don't buy it"] = "los vendedores no lo compran"
  L["the crafted item has no price, %s has seen none on sale"] =
    "el objeto fabricado no tiene precio, %s no ha visto ninguno en venta"
  L["|cffff4040Sells for nothing|r: vendors don't buy it"] =
    "|cffff4040No se vende por nada|r: los vendedores no lo compran"
  L["as Sell: Safe counts them, under Disenchant"] = "como los cuenta Venta: segura, en Desencantar"
  L["sold on the auction house after the cut"] = "vendidos en la casa de subastas tras la comisión"
  L["Master Chef %d: %.1f made per craft on average"] = "Master Chef %d: %.1f por fabricación de media"
  L["Master Chef %d, tried, not read: %.1f made per craft on average"] =
    "Master Chef %d, probado, no leído: %.1f por fabricación de media"
  L["|cffff4040Price from %s|r: none listed in %s's scans since, so search for it before crafting"] =
    "|cffff4040Precio de %s|r: ninguno en venta en los escaneos de %s desde entonces, así que búscalo " ..
    "antes de fabricar"
  L["|cffff4040Vendors pay more than the auction house: vendor it instead|r"] =
    "|cffff4040Los vendedores pagan más que la casa de subastas: mejor véndelo a un vendedor|r"
  L["|cffa0a0a0Sell: Safe counts no auction sale: %s|r"] =
    "|cffa0a0a0Venta: segura no cuenta ninguna venta en subasta: %s|r"
  L["it has no auction price"] = "no tiene precio en subasta"
  L["%s has no sales for it"] = "%s no tiene ventas suyas"
  L["it doesn't sell fast"] = "no se vende rápido"
  L["another source says it doesn't sell, %s"] = "otra fuente dice que no se vende, %s"
  L["the vendor pays more"] = "el vendedor paga más"
  L["If it doesn't sell: %s%s"] = "Si no se vende: %s%s"
  L["vendor it for %s"] = "véndelo a un vendedor por %s"
  L["it can't be vendored"] = "no se puede vender a un vendedor"
  L[", lose the %s deposit (%d h)"] = ", pierdes el depósito de %s (%d h)"
  L[", less the deposit (%d h)"] = ", menos el depósito (%d h)"
  L["about %d%% chance it sells, %s: "] = "un %d%% de probabilidad de venderse, %s: "
  L["and no loss if it doesn't"] = "y sin pérdida si no"
  L["worth the risk above %d%%"] = "vale el riesgo por encima del %d%%"
  L["%d%% less"] = "un %d%% menos"
  L["%d%% more"] = "un %d%% más"
  L["1c under the cheapest auction, %s"] = "1c por debajo de la subasta más barata, %s"
  L["capped at %s"] = "limitado a %s"
  L["; Sell: Safe counts it"] = "; Venta: segura lo cuenta"
  L["%.1f days"] = "%.1f días"
  L[" at its usual price"] = " a su precio habitual"
  L["%s each"] = "%s c/u"
  L["price unknown"] = "precio desconocido"
  L["returned"] = "devuelta"
  L["(vendor)"] = "(vendedor)"
  L["Makes no item (e.g. an enchant); not priced."] = "No crea ningún objeto (p. ej. un encantamiento); sin precio."
  L["|cffa0a0a0Auction materials are priced from every auction seen of them, cheapest first (the oldest %s ago).|r"] =
    "|cffa0a0a0Los materiales de subasta se valoran con todas sus subastas vistas, de la más barata a la más cara " ..
    "(la más antigua, de hace %s).|r"
  L["|cffa0a0a0Only the lowest price known for %s: select it in %s's search results, or do a full scan " ..
    "with \"alternate slower scan mode\" on, to price every auction.|r"] =
    "|cffa0a0a0Solo se conoce el precio más bajo de %s: selecciónalo en los resultados de búsqueda de %s, " ..
    "o haz un escaneo completo con el \"modo de escaneo alternativo\" activado, para valorar todas las subastas.|r"
  L["%s has no sales of it"] = "%s no tiene ventas suyas"
  L["sales data needs %s"] = "los datos de ventas necesitan %s"
  L["Stops at %d: the next craft costs %d%% more (%s %s to %s)."] =
    "Para en %d: la siguiente fabricación cuesta un %d%% más (%s de %s a %s)."
  L["Stops at %d: the next craft makes %s, under the %d%% it needs (%d%% of the first craft's %d%%, at least %d%%)."] =
    "Para en %d: la siguiente fabricación gana %s, menos del %d%% que necesita (el %d%% del %d%% de la primera, al " ..
    "menos un %d%%)."
  L["less"] = "menos"
  L["Stops at %d: what your gold buys (%s)."] = "Para en %d: lo que compra tu oro (%s)."
  L["Stops at %d: the materials your last scan listed."] = "Para en %d: los materiales en venta en tu último escaneo."
  L["Stops at 1: it has a cooldown."] = "Para en 1: tiene tiempo de reutilización."
  L["Stops at %d: what sells in %s days%s, at %s's pace."] =
    "Para en %d: lo que se vende en %s días%s, al ritmo de %s."
  L["Stops at %d, the most crafts TiboCraftProfit works out."] =
    "Para en %d, el máximo de fabricaciones que calcula TiboCraftProfit."
  L["No best size: one craft makes %d%%, under the least %d%% set in Settings, Prices."] =
    "Sin mejor tamaño: una fabricación gana un %d%%, menos del mínimo del %d%% fijado en Ajustes, Precios."
  L["Your gold (%s) doesn't pay for one craft."] = "Tu oro (%s) no paga una fabricación."
  L["Not one craft's worth of %s sells in %s days (%s's pace)."] =
    "Ni lo de una fabricación de %s se vende en %s días (ritmo de %s)."
  L["Not one craft's worth sells in %s days (%s's pace)."] =
    "Ni lo de una fabricación se vende en %s días (ritmo de %s)."
  L["Its materials cost the same at any size: only their lowest auction is known (Scan materials prices every " ..
    "auction), or vendors sell them."] =
    "Sus materiales cuestan lo mismo con cualquier tamaño: solo se conoce su subasta más barata (Buscar materiales " ..
    "valora todas las subastas), o los venden vendedores."
  L["One craft's sale counts for %s, not today's %s: a price more than %d%% over the usual may not hold for a batch."] =
    "La venta de una fabricación cuenta por %s, no por los %s de hoy: un precio más de un %d%% por encima del " ..
    "habitual puede no mantenerse para un lote."
  L["Disenchant, each of %d"] = "Desencantar, cada uno de los %d"
  L["binds on pickup, so whoever crafts it disenchants it"] =
    "se liga al recogerlo, así que lo desencanta quien lo fabrique"
  L["binds on equip, so any of your characters can"] =
    "se liga al equiparlo, así que puede cualquiera de tus personajes"
  L["binding not known yet"] = "aún no se sabe cómo se liga"
  L["%s crafts it, with Enchanting %d"] = "lo fabrica %s, con Encantamiento %d"
  L["none of your characters knows the recipe"] = "ninguno de tus personajes conoce la receta"
  L["your best, %s, has Enchanting %d"] = "tu mejor personaje, %s, tiene Encantamiento %d"
  L["none of your characters has Enchanting"] = "ninguno de tus personajes tiene Encantamiento"
  L["Probably a trainer: learn level unknown (visit a trainer to record it)"] =
    "Probablemente un instructor: nivel para aprenderla desconocido (visita a un instructor para registrarlo)"
  L["Source unknown; the game data looks incomplete, so it may not be obtainable"] =
    "Origen desconocido; los datos del juego parecen incompletos, así que puede que no se pueda conseguir"
  L["vendor %s"] = "vendedor %s"
  L["vendor (limited) %s"] = "vendedor (limitado) %s"
  L["; no professions detected, showing all recipes"] = "; no se detectaron profesiones, se muestran todas las recetas"
  L[", known or learnable"] = ", conocidas o que se pueden aprender"
  L["|cffffd100Top %d crafts for %s|r (%d fully priced%s)"] =
    "|cffffd100Las %d mejores fabricaciones de %s|r (%d con todos sus precios%s)"
  L["|cffffd100Top %d crafts|r (%d fully priced%s)"] =
    "|cffffd100Las %d mejores fabricaciones|r (%d con todos sus precios%s)"
  L["  (not learned)"] = "  (no aprendida)"
  L["/tcp - open the TiboCraftProfit window"] = "/tcp - abre la ventana de TiboCraftProfit"
  L["/tcp config - TiboCraftProfit's settings"] = "/tcp config - los ajustes de TiboCraftProfit"
  L["/tcp top [count] [profession] - most profitable known or learnable crafts"] =
    "/tcp top [cantidad] [profesión] - las fabricaciones más rentables, conocidas o que se pueden aprender"
  L["/tcp <recipe name> - cost and profit breakdown for one recipe"] =
    "/tcp <nombre de la receta> - desglose de coste y beneficio de una receta"
  L["/tcp path - level Enchanting and your other profession together, from %s's routes"] =
    "/tcp path - sube Encantamiento y tu otra profesión a la vez, con las rutas de %s"
  L["/tcp tooltip - show or hide craft costs, disenchant values and where recipes are had in item tooltips"] =
    "/tcp tooltip - muestra u oculta costes de fabricación, valores de desencantamiento y dónde se consiguen las " ..
    "recetas en los tooltips de objetos"
  L["/tcp lists - delete the shopping lists TiboCraftProfit made"] =
    "/tcp lists - borra las listas de compras que creó TiboCraftProfit"
  L["/tcp minimap - show or hide the minimap button"] = "/tcp minimap - muestra u oculta el botón del minimapa"
  L["/tcp changelog - what's new in each update"] = "/tcp changelog - las novedades de cada actualización"
  L["For bug reports and sharing data:"] = "Para informar de errores y compartir datos:"
  L["/tcp export - copy what you've recorded (trainers, merchants and disenchants) to share"] =
    "/tcp export - copia lo que has registrado (instructores, mercaderes y desencantamientos) para compartirlo"
  L["/tcp debug - details to include in a bug report"] = "/tcp debug - detalles para incluir en un informe de error"
  L["/tcp testdisenchant - show the \"didn't expect\" popup after your next disenchant"] =
    "/tcp testdisenchant - muestra la ventana de \"no lo esperaba\" tras tu próximo desencantamiento"
  L["Unknown profession \"%s\""] = "Profesión desconocida \"%s\""
  L["TiboCraftProfit: debug info"] = "TiboCraftProfit: info de depuración"
  L["Press Ctrl+C (Cmd+C on Mac) to copy, then paste it into your bug report, a comment on TiboCraftProfit's " ..
    "CurseForge page."] =
    "Pulsa Ctrl+C (Cmd+C en Mac) para copiarlo y pégalo en tu informe de error, un comentario en la página de " ..
    "TiboCraftProfit en CurseForge."
  L["No recipe matching \"%s\""] = "Ninguna receta coincide con \"%s\" (escribe su nombre en inglés)"
  L["TiboCraftProfit's data is from client build %d, and your game is %s. It takes vendor prices and " ..
    "your recipes' materials from the game; skill levels and other recipes may be out of date until TiboCraftProfit " ..
    "is updated."] =
    "Los datos de TiboCraftProfit son de la versión %d del cliente, y tu juego es la %s. Toma del juego " ..
    "los precios de los vendedores y los materiales de tus recetas; los niveles de habilidad y otras recetas pueden " ..
    "estar desfasados hasta que se actualice TiboCraftProfit."

  -- Flow.lua
  L["disenchanting what you crafted"] = "desenc. lo fabricado"
  L["disenchanting what you bought"] = "desenc. lo comprado"
  L["disenchanting what you had"] = "desenc. lo que tenías"
  L["not bought or made since"] = "anterior al registro"
  L["bought"] = "comprado"
  L["crafted"] = "fabricado"
  L["disenchanted"] = "desencantado"
  L["Don't sell at today's price"] = "No vendas al precio de hoy"
  L["list at %s or more not to lose"] = "ponlo a %s o más para no perder"
  L["Sells at a profit today"] = "Hoy se vende con beneficio"
  L["Today, after the cut"] = "Hoy, tras la comisión"
  L["Margin each"] = "Margen c/u"
  L["Today's price is after the auction house's cut: it lists at %s."] =
    "El precio de hoy es tras la comisión de la casa de subastas: está a la venta a %s."
  L["Break-even price"] = "Precio para no perder"
  L["Break-even price: the lowest price that pays back what one cost, after the cut."] =
    "Precio para no perder: el más bajo que recupera lo que costó uno, tras la comisión."
  L["Last sale"] = "Última venta"
  L["Last return"] = "Última devolución"
  L["Last %d days"] = "Últimos %d días"
  L["Since recording began"] = "Desde que empezó el registro"
  L["(%s each)"] = "(%s c/u)"
  L["To vendors"] = "A vendedores"
  L["Sold: what came after the auction house's cut."] = "Vendidos: lo que llegó tras la comisión de la casa de subastas."
  L["Cost: what the ones sold cost, the oldest first."] = "Coste: lo que costaron los vendidos, los más antiguos primero."
  L["No known cost"] = "Sin coste conocido"
  L["No known cost: not seen bought or made since recording began, so Profit leaves out what they sold for."] =
    "Sin coste conocido: no se vieron comprar ni hacer desde que empezó el registro, así que el beneficio deja fuera " ..
    "lo que se sacó por ellos."
  L["not known"] = "desconocido"
  L["Deposits lost"] = "Depósitos perdidos"
  L["Written off"] = "Dados de baja"
  L["Lost"] = "Perdido"
  L["Lost: the cost of what was written off or disenchanted for nothing."] =
    "Perdido: lo que costó lo dado de baja o desencantado sin obtener nada."
  L["Deposits lost: on auctions that came back unsold."] = "Depósitos perdidos: en subastas devueltas sin vender."
  L["By origin"] = "Por origen"
  L["%d left at %s"] = "quedan %d a %s"
  L["Origin: %s."] = "Origen: %s."
  L["Sales, %s"] = "Ventas, %s"
  L["Sales, %s to %s"] = "Ventas, del %s al %s"
  L["~: estimated, as some materials weren't seen bought: they count at their price when you crafted."] =
    "~: estimado, pues no se vio comprar algunos materiales: cuentan a su precio de cuando fabricaste."
  L["Loss"] = "Pérdida"
  L["No cost known: TiboCraftProfit didn't see these bought or made since it began recording."] =
    "Coste desconocido: TiboCraftProfit no los vio comprar ni hacer desde que empezó a registrar."
  L["sold %d"] = "vendidos %d"
  L["from %s"] = "de %s"

  -- Known.lua
  L["Open your %s window first, then click the recipe again."] =
    "Abre primero tu ventana de %s y luego vuelve a hacer clic en la receta."

  -- Minimap.lua
  L["Click: open or close the window"] = "Clic: abrir o cerrar la ventana"
  L["Right-click: settings"] = "Clic derecho: ajustes"
  L["TiboCraftProfit: minimap button hidden; /tcp minimap to show it again"] =
    "TiboCraftProfit: botón del minimapa oculto; /tcp minimap para volver a mostrarlo"
  L["TiboCraftProfit: minimap button shown"] = "TiboCraftProfit: botón del minimapa visible"

  -- Options.lua
  L["Prices"] = "Precios"
  L["Selling"] = "Venta"
  L["Layout"] = "Diseño"
  L["General"] = "General"
  L["Forget the auctions TiboCraftProfit has seen on this realm? Batches are priced from %s's lowest " ..
    "prices until a full scan, a search or Scan materials sees them again."] =
    "¿Olvidar las subastas que TiboCraftProfit ha visto en este reino? Los lotes se valoran con los precios más " ..
    "bajos de %s hasta que un escaneo completo, una búsqueda o Buscar materiales las vea de nuevo."
  L["TiboCraftProfit's settings open beside its own window, so your other windows stay open."] =
    "Los ajustes de TiboCraftProfit se abren junto a su propia ventana, así que tus otras ventanas siguen abiertas."
  L["Open TiboCraftProfit settings"] = "Abrir los ajustes"
  L["In bags"] = "En las bolsas"
  L["In the bank"] = "En el banco"
  L["On other characters"] = "En otros personajes"
  L["Materials held there are left out of a shopping list. On all your characters."] =
    "Los materiales que tienes ahí se dejan fuera de la lista de compras. En todos tus personajes."
  L["Prices and crafting"] = "Precios y fabricación"
  L["Seconds to switch recipe"] = "Segundos para cambiar de receta"
  L["Added to a batch's time for each recipe it uses (the crafted item and the materials you make), for Time and " ..
    "Gold/h. 0 to 120."] =
    "Se suman al tiempo de un lote por cada receta que usa (el objeto fabricado y los materiales que haces), para " ..
    "Tiempo y Oro/h. De 0 a 120."
  L["Best batch: price jump, %"] = "Mejor lote: salto de precio, %"
  L["Best batch buys until one more craft would cost this much more than the one before, as a material's cheaper " ..
    "auctions run out."] =
    "Mejor lote compra hasta que una fabricación más costaría esto más que la anterior, a medida que se acaban las " ..
    "subastas baratas de un material."
  L["Best batch: least margin, %"] = "Mejor lote: margen mínimo, %"
  L["Best batch stops buying once the next craft would make less than this on what it costs."] =
    "Mejor lote deja de comprar cuando la siguiente fabricación ganaría menos que esto sobre lo que cuesta."
  L["Best batch: share of first margin, %"] = "Mejor lote: parte del primer margen, %"
  L["Best batch also stops once the next craft would make less than this share of the first craft's margin: at 50, " ..
    "a first craft making 22% stops when the next makes under 11%. What to do has its own limits, by its Goal."] =
    "Mejor lote también para cuando la siguiente fabricación ganaría menos que esta parte del margen de la primera: " ..
    "con 50, si la primera gana un 22% para cuando la siguiente gana menos de un 11%. Qué hacer tiene sus propios límites, según su Objetivo."
  L["Saved auctions"] = "Subastas guardadas"
  L["Every auction TiboCraftProfit has seen of each material, to price batches cheapest first. Forget them if they " ..
    "look out of date."] =
    "Cada subasta que TiboCraftProfit ha visto de cada material, para valorar los lotes de la más barata a la más " ..
    "cara. Olvídalas si parecen desfasadas."
  L["Forget %d material"] = "Olvidar %d material"
  L["Forget %d materials"] = "Olvidar %d materiales"
  L["None saved"] = "Ninguna guardada"
  L["Legacy perks"] = "Ventajas de Legacy"
  L["Try other ranks"] = "Probar otros rangos"
  L["Every calculation uses the ranks below instead of those read from this character (the Resell view, shopping " ..
    "lists and tooltips too), to see whether spending the points pays. Off: the ranks read again."] =
    "Todos los cálculos usan los rangos de abajo en lugar de los leídos de este personaje (también la vista " ..
    "Reventa, las listas de compras y los tooltips), para ver si compensa gastar los puntos. Apagado: otra vez los " ..
    "rangos leídos."
  L["Master Chef"] = "Master Chef"
  L["The Master Chef rank to try: a 10% chance per rank that a Cooking craft makes one more. Counts while Try other " ..
    "ranks is on."] =
    "El rango de Master Chef que probar: un 10% de probabilidad por rango de que una fabricación de Cocina haga una " ..
    "más. Cuenta mientras Probar otros rangos está encendido."
  L["Bartering"] = "Bartering"
  L["The Bartering rank to try: vendors' gold prices 5% lower per rank. Counts while Try other ranks is on."] =
    "El rango de Bartering que probar: los precios en oro de los vendedores un 5% más bajos por rango. Cuenta " ..
    "mientras Probar otros rangos está encendido."
  L["%d, read"] = "%d, leído"
  L["Shopping list: skip what you hold"] = "Lista de compras: sin lo que tienes"
  L["Shopping lists made"] = "Listas de compras creadas"
  L["TiboCraftProfit's lists"] = "Listas de TiboCraftProfit"
  L["Deletes every shopping list TiboCraftProfit made, the old ones of each recipe too, after asking. Your own lists " ..
    "and other addons' stay. Also /tcp lists."] =
    "Borra todas las listas de compras que creó TiboCraftProfit, también las antiguas de cada receta, tras preguntar. " ..
    "Las tuyas y las de otros addons se quedan. También /tcp lists."
  L["Delete %d list"] = "Borrar %d lista"
  L["Delete %d lists"] = "Borrar %d listas"
  L["Delete every shopping list TiboCraftProfit made (%d)? Those named \"TiboCraftProfit\" and the old ones of each " ..
    "recipe, \"Profit: <recipe>\" too. Your own lists and other addons' stay. This can't be undone."] =
    "¿Borrar todas las listas de compras que creó TiboCraftProfit (%d)? Las llamadas «TiboCraftProfit» y las antiguas de " ..
    "cada receta, también «Profit: <receta>». Las tuyas y las de otros addons se quedan. No se puede deshacer."
  L["|cffffd100TiboCraftProfit:|r there are no shopping lists of its own to delete."] =
    "|cffffd100TiboCraftProfit:|r no hay listas de compras suyas que borrar."
  L["Selling pace (with %s)"] = "Ritmo de venta (con %s)"
  L["Stock colors, in days"] = "Colores de Stock, días"
  L["The Stock column: days for what's listed of an item, plus your batch, to sell at %s's estimated sales: " ..
    "green under the first, white under the second, yellow under the third, grey beyond. Sell: Safe counts the AH " ..
    "only for green."] =
    "La columna Stock: días para que se venda lo que hay en venta de un objeto, más tu lote, según las ventas " ..
    "estimadas de %s: verde por debajo del primero, blanco del segundo, amarillo del tercero, gris por " ..
    "encima. Venta: segura solo cuenta la subasta en verde."
  L["Usual price over 30 days"] = "Precio habitual de 30 días"
  L["%s's median over 30 days instead of 7: steadier, but slower to follow a real change in price."] =
    "La mediana de %s de 30 días en vez de 7: más estable, pero más lenta en seguir un cambio real de precio."
  L["Inflated price, % above usual"] = "Precio inflado, % sobre el habitual"
  L["An auction price this far above %s's usual one gets a red ^, Sell: Safe counts the vendor, and Best " ..
    "batch counts the sale at no more than it."] =
    "Un precio de subasta así de por encima del habitual de %s lleva un ^ rojo, Venta: segura cuenta el " ..
    "vendedor, y Mejor lote cuenta la venta como mucho a ese precio."
  L["Safe price"] = "Precio seguro"
  L["The most Sell: Safe counts for an item that sells fast, when %s's price is higher: lower ones are " ..
    "safer against a price that swings."] =
    "Lo máximo que cuenta Venta: segura para un objeto que se vende rápido, cuando el precio de %s es " ..
    "mayor: los más bajos son más seguros ante un precio que oscila."
  L["Whether the Crafts and Disenchant views show this column. A hidden column's room goes to the recipe's name, " ..
    "which always shows. Cost, Sells for and Time start hidden: a recipe's details give them."] =
    "Si las vistas Fabricaciones y Desencantar muestran esta columna. El espacio de una columna oculta pasa al " ..
    "nombre de la receta, que siempre se muestra. Coste, Venta y Tiempo empiezan ocultas: las dan los " ..
    "detalles de la receta."
  L["Disenchanting"] = "Desencantamiento"
  L["The views Disenchant (crafted) and Disenchant from the AH, and the Disenchant part of a recipe's details."] =
    "Las vistas Desencantar (fabricado) y Desencantar de la subasta, y la parte Desencantar de los detalles de una " ..
    "receta."
  L["Columns and details"] = "Columnas y detalles"
  L["Shows every column and every part of a recipe's details."] =
    "Muestra todas las columnas y todas las partes de los detalles de una receta."
  L["Show everything"] = "Mostrar todo"
  L["%s. Whether a recipe's details show it; the name and skill lines always show."] =
    "%s. Si los detalles de una receta lo muestran; las líneas del nombre y la habilidad siempre se muestran."
  L["Columns in Crafts and Disenchant"] = "Columnas en Fabricaciones y Desencantar"
  L["Recipe details"] = "Detalles de la receta"
  L["%s. Optional: without it, or switched off here, TiboCraftProfit leaves that out."] =
    "%s. Opcional: sin él, o desactivado aquí, TiboCraftProfit deja eso fuera."
  L["Switching it off also stops its auction prices."] = "Desactivarlo también deja fuera sus precios de subasta."
  L["Another say on whether an item sells: in Stock, Confidence, Best batch, a recipe's details and Sell: Safe"] =
    "Otra opinión sobre si un objeto se vende: en Stock, Confianza, Mejor lote, los detalles de una receta y Venta: segura"
  L["not installed"] = "no instalado"
  L["Window"] = "Ventana"
  L["Minimap button"] = "Botón del minimapa"
  L["The button on the minimap's edge: a click opens the window, a right-click these settings. On all your " ..
    "characters."] =
    "El botón del borde del minimapa: un clic abre la ventana, un clic derecho estos ajustes. En todos tus personajes."
  L["Craft, disenchant and recipes in tooltips"] = "Coste, desencantar y recetas en tooltips"
  L["Craft cost and disenchant value in item tooltips, whether today is a good time to buy or sell it, and where a " ..
    "recipe is had and at what price; hold Shift for each disenchant material with its chance and price, and every " ..
    "vendor of a recipe. On all your characters."] =
    "Coste de fabricación y valor de desencantamiento en los tooltips de objetos, si hoy es buen momento para " ..
    "comprarlo o venderlo, y dónde se consigue una receta y a qué precio; mantén Mayús para ver cada material de " ..
    "desencantamiento con su probabilidad y precio, y cada vendedor de una receta. En todos tus personajes."
  L["Other addons"] = "Otros addons"
  L["Credits"] = "Créditos"
  L["What's new"] = "Novedades"
  L["The release notes, newest first. Also /tcp changelog."] =
    "Las notas de versión, la más nueva primero. También /tcp changelog."
  L["Read"] = "Leer"
  L["Your recordings"] = "Tus registros"
  L["The trainer levels, merchant items and disenchant results you've seen, as text to share. Also /tcp export."] =
    "Los niveles de instructor, objetos de mercader y resultados de desencantamiento que has visto, como texto para " ..
    "compartir. También /tcp export."
  L["Export"] = "Exportar"
  L["Debug info"] = "Info de depuración"
  L["What TiboCraftProfit found of the game and the other addons, for a bug report. Also /tcp debug."] =
    "Lo que TiboCraftProfit encontró del juego y de los otros addons, para un informe de error. También /tcp debug."
  L["Show"] = "Mostrar"
  L["Settings"] = "Ajustes"

  -- Path.lua
  L["recipe %s"] = "receta %s"
  L["first craft %s"] = "antes fabrica %s"
  L["disenchant them: ~%s"] = "desencántalos: ~%s"
  L["%d %s (%d from your disenchants)"] = "%d %s (%d de tus desencantamientos)"
  L["uses %s"] = "usa %s"
  L["Left over from disenchanting: ~%s (sell or keep)"] = "Sobra de desencantar: ~%s (véndelo o guárdalo)"
  L["%s gives the first %d recipes of a route: type /tcp path again once you're past these."] =
    "%s da las primeras %d recetas de una ruta: vuelve a escribir /tcp path cuando las hayas pasado."
  L["TiboCraftProfit: /tcp path needs %s, which plans each profession's route."] =
    "TiboCraftProfit: /tcp path necesita %s, que planea la ruta de cada profesión."
  L["TiboCraftProfit: %s is still loading, try again in a moment."] =
    "TiboCraftProfit: %s aún se está cargando, inténtalo de nuevo en un momento."
  L["TiboCraftProfit: %s didn't give its routes."] = "TiboCraftProfit: %s no dio sus rutas."
  L["TiboCraftProfit: /tcp path is for a character with Enchanting and a profession that crafts gear."] =
    "TiboCraftProfit: /tcp path es para un personaje con Encantamiento y una profesión que fabrica equipo."
  L["%s %d to %d, Enchanting %d to %d"] = "%s de %d a %d, Encantamiento de %d a %d"
  L["Profession path"] = "Ruta de profesiones"
  L["%s. %s's routes to the targets on its route page, crossed by TiboCraftProfit with today's prices " ..
    "each time you type /tcp path or %s's routes change. Not counting what you hold."] =
    "%s. Las rutas de %s a los objetivos de su página de rutas, cruzadas por TiboCraftProfit con los " ..
    "precios de hoy al escribir /tcp path o cuando cambian las rutas de %s. Sin contar lo que tienes."
  L["(train it first)"] = "(apréndela antes)"

  -- Record.lua
  L["Copy export"] = "Copiar exportación"
  L["Close"] = "Cerrar"
  L["TiboCraftProfit: your next disenchant will show the \"didn't expect\" popup as a test."] =
    "TiboCraftProfit: tu próximo desencantamiento mostrará como prueba la ventana de \"no lo esperaba\"."
  L["%sTiboCraftProfit: disenchanting %s gave %s, which TiboCraftProfit didn't expect%s.\n\nPlease leave a comment " ..
    "on TiboCraftProfit's CurseForge page with your /tcp export so we can add it."] =
    "%sTiboCraftProfit: desencantar %s dio %s, que TiboCraftProfit no esperaba%s.\n\nDeja un comentario en la " ..
    "página de TiboCraftProfit en CurseForge con tu /tcp export para que podamos añadirlo."
  L["(Test) "] = "(Prueba) "
  L[" (it didn't know this item could be disenchanted)"] = " (no sabía que este objeto se podía desencantar)"

  -- Tooltip.lua
  L["Disenchant value"] = "Valor al desencantar"
  L["Craft cost (known)"] = "Coste de fabricación (receta conocida)"
  L["Craft cost |cff808080(not known)|r"] = "Coste de fabricación |cff808080(receta no conocida)|r"
  L["makes %d"] = "da %d"
  L["Good time to buy"] = "Buen momento para comprar"
  L["Fair time to sell"] = "Momento aceptable para vender"
  L["Good time to sell"] = "Buen momento para vender"
  L["Best time to sell"] = "El mejor momento para vender"
  L["Auction price as usual"] = "Precio de subasta normal"
  L["  Profit (auction house)"] = "  Beneficio (casa de subastas)"
  L["TiboCraftProfit: disenchant values, craft costs and recipe sources in item tooltips on"] =
    "TiboCraftProfit: valores de desencantamiento, costes de fabricación y origen de recetas en los tooltips de " ..
    "objetos activados"
  L["TiboCraftProfit: disenchant values, craft costs and recipe sources in item tooltips off; /tcp tooltip to turn " ..
    "it back on"] =
    "TiboCraftProfit: valores de desencantamiento, costes de fabricación y origen de recetas en los tooltips de " ..
    "objetos desactivados; /tcp tooltip para volver a activarlos"
  L["Buy recipe: %s"] = "Comprar receta: %s"
  L["Buy recipe (limited): %s"] = "Comprar receta (limitada): %s"
  L["Buy recipe"] = "Comprar receta"
  L["Buy recipe (limited)"] = "Comprar receta (limitada)"
  L["Recipe from"] = "La receta sale de"
  L["Auction house: dearer than the vendor"] = "Subasta: más cara que el vendedor"

  -- UI.lua
  L["Favorites"] = "Favoritas"
  L["Known only"] = "Solo conocidas"
  L["Known by my characters"] = "De mis personajes"
  L["Known + available"] = "Disponibles"
  L["All recipes"] = "Todas las recetas"

  -- The Resell view
  L["Resell"] = "Reventa"
  L["Which vendors sell a recipe, where they stand and which faction they serve, in the Resell view"] =
    "Qué vendedores venden una receta, dónde están y a qué facción atienden, en la vista Reventa"
  L["Who sells it"] = "Quién la vende"
  L["place unknown"] = "lugar desconocido"
  L["  Not on sale on your visit of %s: sold out, most likely. It comes back after a while."] =
    "  No estaba a la venta en tu visita del %s: lo más probable es que estuviera agotada. Vuelve al cabo de un tiempo."
  L["  No limit on your visit of %s."] = "  Sin límite en tu visita del %s."
  L["  Limited: %d left on your visit of %s."] = "  Limitada: quedaban %d en tu visita del %s."
  L["Install %s for where each vendor stands."] = "Instala %s para saber dónde está cada vendedor."
  L["Profit each"] = "Beneficio por una"
  L["Vendor price"] = "Precio del vendedor"
  L["Lowest auction"] = "Subasta más barata"
  L["%d left"] = "quedan %d"
  L["visited %s"] = "visitado el %s"
  L["not visited"] = "sin visitar"
  L["vendors have few of it"] = "los vendedores tienen pocas"
  L["Friendly to neither faction at first: it may want reputation."] =
    "De entrada no es amistoso con ninguna facción: puede que pida reputación."
  L["Auction price"] = "Precio en subasta"
  L["Listed when last seen"] = "A la venta la última vez"
  L["Deposit"] = "Depósito"
  L["Reputation"] = "Reputación"
  L["Your standing"] = "Tu reputación"
  L["Profit each is after the cut, at the lower of the lowest auction and the usual price."] =
    "El beneficio por una es tras la comisión, al menor de los dos precios: la subasta más barata y el habitual."
  L["Usual price: the median of its sales over %d days, by %s."] =
    "Precio habitual: la mediana de sus ventas en %d días, según %s."
  L["Usual price: the middle of its lowest price on each of %d days."] =
    "Precio habitual: la mediana de su precio más bajo de cada uno de %d días."
  L["The deposit is lost if it doesn't sell."] = "El depósito se pierde si no se vende."
  L["Sold out: most likely; it comes back after a while."] =
    "Agotada: lo más probable; vuelve al cabo de un tiempo."
  L["Show on the map"] = "Ver en el mapa"
  L["Marks %s with the game's waypoint (%s), in place of the one you have, and opens the map there. With several " ..
    "vendors, the first on the list above that your faction can buy from."] =
    "Marca a %s con la marca de ruta del juego (%s), en lugar de la que tengas, y abre el mapa ahí. Si hay varios " ..
    "vendedores, el primero de la lista de arriba al que tu facción puede comprar."
  L["No vendor your faction can buy from has a known point on the map."] =
    "Ningún vendedor al que tu facción pueda comprar tiene un punto conocido en el mapa."
  L["How long each vendor takes to reach and a route through the ones you pick, in the Resell view"] =
    "Cuánto se tarda en llegar a cada vendedor y una ruta por los que elijas, en la vista Reventa"
  L["Its count of the materials you and your other characters hold, in place of TiboCraftProfit's own"] =
    "Su recuento de los materiales que tienen tú y tus otros personajes, en lugar del de TiboCraftProfit"
  L["Trip"] = "Viaje"
  L["About how long it takes to get there from where you are, by %s: on foot, by the flights you " ..
    "know, boats and zeppelins, or with your hearthstone when it's ready. It walks everywhere until you open a " ..
    "flight master's map, once on each continent: that's how it learns your flights. ?: it can't say now (in combat, " ..
    "on a flight). -: it knows no way."] =
    "Más o menos lo que se tarda en llegar desde donde estás, según %s: a pie, con los vuelos que " ..
    "conoces, barcos y zepelines, o con tu piedra de hogar si está lista. Irá siempre " ..
    "a pie hasta que abras el mapa de un maestro de vuelo, una vez en cada continente: así aprende tus vuelos. ?: " ..
    "ahora no puede decirlo (en combate, en un vuelo). -: no conoce ningún camino."
  L["~%dm"] = "~%d min"
  L["~%dh %02dm"] = "~%d h %02d min"
  L["Take me there"] = "Llévame"
  L["Route (%d)"] = "Ruta (%d)"
  L["Calculating..."] = "Calculando..."
  L["Planning..."] = "Calculando..."
  L["Route"] = "Ruta"
  L["Guides you with %s, in place of any journey under way, through the vendors of the recipes " ..
    "with a tick, in the quickest order; with none, to the selected one's. Right-click a recipe to tick it or not. " ..
    "Up to %d vendors. If it walks where you have a flight, open a flight master's map once on that continent."] =
    "Te guía con %s, en lugar del viaje que tengas en marcha, por los vendedores de las recetas " ..
    "marcadas, en el orden más rápido; si no hay ninguna, hasta el de la seleccionada. Haz clic derecho en una receta " ..
    "para marcarla o quitarle la marca. Hasta %d vendedores. Si va a pie donde tienes un vuelo, abre una vez el mapa " ..
    "de un maestro de vuelo de ese continente."
  L["Tick all"] = "Marcar todas"
  L["Untick all"] = "Desmarcar todas"
  L["Every recipe listed, for the route. Right-click one to change only that one."] =
    "Todas las recetas de la lista, para la ruta. Haz clic derecho en una para cambiar solo esa."
  L["Add to the route"] = "Añadir a la ruta"
  L["Take off the route"] = "Quitar de la ruta"
  L["A route can't be planned in combat."] = "No se puede calcular una ruta en combate."
  L["A route can't be planned now: you're on a flight or in a dungeon, or the maps are still loading."] =
    "Ahora no se puede calcular una ruta: estás en un vuelo o en una mazmorra, o aún se cargan los mapas."
  L["%s didn't take the route: look whether its journeys are on."] =
    "%s no aceptó la ruta: mira si tiene activados los viajes."
  L["%s didn't take the route."] = "%s no aceptó la ruta."
  L["Route: %s puts these vendors in its quickest order and starts once it has planned it; its window shows the " ..
    "order."] =
    "Ruta: %s pone estos vendedores en su orden más rápido y empieza en cuanto la tiene calculada; su ventana " ..
    "muestra el orden."
  L["Route: %s"] = "Ruta: %s"
  L["To buy them all: %s"] = "Comprarlas todas: %s"
  L["Profit if they sell: %s"] = "Beneficio si se venden: %s"
  L["Recipes left out: %d. A route takes %d vendors."] =
    "Recetas que se quedan fuera: %d. En una ruta caben %d vendedores."
  L["%s is on sale here for %s: about %s of profit."] = "%s está a la venta aquí por %s: unos %s de beneficio."
  L[" %d left."] = " Quedan %d."
  L["Least profit, in gold"] = "Beneficio mínimo, en oro"
  L["The recipes to list, alert of and mark: the ones that make at least this much each, after the auction house's " ..
    "cut."] =
    "Las recetas que se muestran, se avisan y se marcan: las que dan al menos esto cada una, tras la comisión."
  L["Oldest auction price, in days"] = "Precio de subasta más antiguo, en días"
  L["Listed column"] = "Columna En venta"
  L["How many are listed of each, and with %s about how many days those and one of yours take to sell. Off " ..
    "at first: the vendor's name and place get less room."] =
    "Cuántas hay a la venta de cada una y, con %s, más o menos cuántos días tardan en venderse esas y una tuya. " ..
    "Apagada al principio: el nombre y el lugar del vendedor tienen menos sitio."
  L["The recipes to list, alert of and mark: the ones whose lowest auction was seen at most this many days ago. An " ..
    "older price says little of today's."] =
    "Las recetas que se muestran, se avisan y se marcan: aquellas cuya subasta más barata se vio hace como mucho " ..
    "estos días. Un precio más antiguo dice poco del de hoy."
  L["Alert at a vendor that has one"] = "Avisar si el vendedor tiene una"
  L["When you open a vendor's window and it sells one of those recipes: across the screen, with its " ..
    "price, its profit and how many are left."] =
    "Al abrir la ventana de un vendedor que vende una de esas recetas: en mitad de la pantalla, con su " ..
    "precio, su beneficio y cuántas quedan."
  L["Mark recipes in the vendor's window"] = "Marcar recetas en la ventana del vendedor"
  L["A green border on each of those recipes, with the gold it makes, and a yellow one on the others it has few of, " ..
    "with a ? when there's no auction price for it yet. Not on recipes that bind on pickup."] =
    "Un borde verde en cada una de esas recetas, con el oro que da, y uno amarillo en las demás de las que tiene " ..
    "pocas, con un ? si aún no hay precio de subasta. No en las recetas que se ligan al recogerlas."
  L["Sound with the alert"] = "Sonido con el aviso"
  L["The raid warning's sound."] = "El sonido de las alertas de banda."
  L["The map can't be marked in combat."] =
    "No se puede marcar el mapa en combate."
  L["Marked %s on the map: %s."] =
    "En el mapa: %s, %s."
  L["The game didn't take the mark for %s: %s."] =
    "El juego no aceptó la marca de %s: %s."
  L["Needs reputation: %s"] = "Necesita reputación: %s"
  L["Needs reputation: %s. Yours: %s"] = "Necesita reputación: %s. La tuya: %s"
  L["The lowest auction is an asking price, the usual one is from sales: few buyers look for a recipe, so list one " ..
    "at a time."] =
    "La subasta más barata es un precio pedido, el habitual sale de ventas: pocos compradores buscan una receta, así " ..
    "que ponlas a la venta de una en una."
  L["These are asking prices, not sales: few buyers look for one, so list one at a time."] =
    "Son precios pedidos, no ventas: pocos compradores buscan una, así que ponlas a la venta de una en una."
  L["A recipe a vendor sells for gold and the auction house asks more for. Click one for every vendor that sells it; " ..
    "with the auction house open, it's searched there too."] =
    "Una receta que un vendedor vende por oro y por la que en la subasta piden más. Haz clic en una para ver todos " ..
    "los vendedores que la tienen; con la casa de subastas abierta, también la busca allí."
  L["Who sells it: one your faction can buy from, in stock on your last visit if any was, the first with a place on " ..
    "the map: the one Show on the map, Trip and the route go to. +1: one more sells it, in its details."] =
    "Quién la vende: uno al que tu facción puede comprar, con existencias en tu última visita si alguno las tenía, el " ..
    "primero con un punto en el mapa: al que van Ver en el mapa, Viaje y la ruta. +1: la vende otro más, en sus " ..
    "detalles."
  L["Where"] = "Dónde"
  L["The vendor's zone, and its coordinates on that zone's map, rounded: its details have them whole."] =
    "La zona del vendedor y sus coordenadas en el mapa de esa zona, redondeadas: en sus detalles están enteras."
  L["sold out"] = "agotada"
  L["no limit"] = "sin límite"
  L["few"] = "pocas"
  L["What the vendor had on your last visit. Few: no visit recorded yet, and vendors have few of it. ?: no visit " ..
    "recorded yet. Sold out: it didn't list it; it comes back after a while."] =
    "Lo que tenía el vendedor en tu última visita. Pocas: aún sin visita registrada, y los vendedores tienen " ..
    "pocas. ?: aún sin visita registrada. Agotada: no la mostraba; vuelve al cabo de un tiempo."
  L["The vendor's price."] = "El precio del vendedor."
  L["Today"] = "Hoy"
  L["%dd"] = "%dd"
  L["Its lowest auction when %s last saw it; 2d: two days ago. Red v: well under the usual price."] =
    "Su subasta más barata la última vez que %s la vio; 2d: hace dos días. v roja: muy por debajo del " ..
    "precio habitual."
  L["Usual"] = "Habitual"
  L["With %s, the middle one of its sales; else of its lowest prices of each day %s saw it: one dear " ..
    "or cheap day doesn't move it. Its details say which."] =
    "Con %s, la mediana de sus ventas; si no, la de sus precios más bajos de cada día que %s la vio: " ..
    "un día caro o barato no la mueve. Sus detalles dicen cuál."
  L["Listed"] = "En venta"
  L["How many were listed when %s last saw it. ~3d: with %s, about how many days those and one of " ..
    "yours take to sell."] =
    "Cuántas había a la venta la última vez que %s la vio. ~3d: con %s, más o menos cuántos días " ..
    "tardan en venderse esas y una tuya."
  L["What one makes at the lower of today's price and the usual one, after the auction house's cut. Today's is an " ..
    "asking price: it may take days to sell."] =
    "Lo que da una al menor entre el precio de hoy y el habitual, tras la comisión de la casa de subastas. El de hoy " ..
    "es un precio pedido: puede tardar días en venderse."
  L["Recipes a vendor sells for gold that go for much more on the auction house: the vendor is far, or keeps few. " ..
    "Nobody needs the profession to buy or sell one. Select one for every vendor that sells it, with its zone and " ..
    "coordinates; TiboCraftProfit records what each one has when you open its window."] =
    "Recetas que un vendedor vende por oro y que en la subasta valen mucho más: el vendedor está lejos o tiene " ..
    "pocas. No hace falta la profesión para comprarlas ni venderlas. Selecciona una para ver todos los vendedores " ..
    "que la tienen, con su zona y coordenadas; TiboCraftProfit apunta lo que tiene cada uno cuando abres su ventana."
  L["%d recipes that make %s or more each, bought from a vendor and sold at the auction house.%s"] =
    "%d recetas que dan %s o más cada una, compradas a un vendedor y vendidas en la casa de subastas.%s"
  L[" (%d more only from the other faction's vendors)"] = " (%d más solo de vendedores de la otra facción)"
  L[" (%d more want a reputation this character lacks)"] = " (%d más piden una reputación que este personaje no tiene)"
  L["Sell: AH"] = "Venta: subasta"
  L["Sell: Vendor"] = "Venta: vendedor"
  L["Sell: Highest"] = "Venta: mejor"
  L["Sell: Safe"] = "Venta: segura"
  L["Crafts"] = "Fabricaciones"
  L["Gold to spend"] = "Oro a gastar"
  L["Gold to earn"] = "Oro a ganar"
  L["Best batch"] = "Mejor lote"
  L["Conf"] = "Conf"
  L["Confidence, 0 to 10: how far to trust this profit. It weighs the chance the item sells against what you lose " ..
    "if it doesn't. Green (7 or more) is a safe bet, red a gamble. Select the recipe for why."] =
    "Confianza, de 0 a 10: cuánto fiarte de este beneficio. Compara la probabilidad de que el objeto se venda con " ..
    "lo que pierdes si no. Verde (7 o más) es apuesta segura, rojo una apuesta arriesgada. Selecciona la receta " ..
    "para ver por qué."
  L["Stock"] = "Stock"
  L["Days for what's listed of the item, plus your batch, to sell, from %s's sales. Green: fast. White: " ..
    "steady. Yellow: slow. Grey: barely sells. Red: its price is far above the usual, so that pace may not hold. " ..
    "With TradeSkillMaster, only the share of auctions that sell over the region counts as sold. A ?: only one of them " ..
    "says, or they don't agree. Select a row for how it comes out."] =
    "Días para que se venda lo que hay en venta del objeto, más tu lote, según las ventas de %s. Verde: " ..
    "rápido. Blanco: a buen ritmo. Amarillo: despacio. Gris: apenas se vende. Rojo: su precio está muy por encima " ..
    "del habitual, así que ese ritmo puede no mantenerse. Con TradeSkillMaster, solo cuenta como vendida la parte " ..
    "de los anuncios que se vende en la región. Un ?: solo lo dice uno de los dos, o no cuadran. Selecciona una " ..
    "fila para ver de dónde sale."
  L["How many crafts this recipe's batch is, for what Batch is set to. A red - means no batch fits: select the " ..
    "recipe for why."] =
    "Cuántas fabricaciones tiene el lote de esta receta, según lo elegido en Lote. Un - rojo significa que no cabe " ..
    "ningún lote: selecciona la receta para ver por qué."
  L["What you keep: what the crafted items sell for, less the auction house's cut and the materials."] =
    "Lo que te queda: lo que se sacan los objetos fabricados, menos la comisión de la casa de subastas y los " ..
    "materiales."
  L["Profit as a share of what the materials cost. 50%: each gold spent comes back as 1g 50s."] =
    "El beneficio como parte de lo que cuestan los materiales. 50%: cada oro gastado vuelve como 1g 50s."
  L["Gold/h"] = "Oro/h"
  L["Profit per hour of crafting: the batch's profit over the time it takes to craft. A red ! means your last scan " ..
    "listed fewer materials than the batch needs."] =
    "Beneficio por hora de fabricación: el beneficio del lote entre el tiempo que lleva fabricarlo. Un ! rojo " ..
    "significa que tu último escaneo tenía en venta menos materiales de los que necesita el lote."
  L["Time"] = "Tiempo"
  L["How long the batch takes to craft."] = "Cuánto se tarda en fabricar el lote."
  L["Recipe"] = "Receta"
  L["Item"] = "Objeto"
  L["The recipe, in the color of your chance of a skill point from it: orange (always), yellow, green (rarely) or " ..
    "grey (never). Click one for its details."] =
    "La receta, en el color de tu probabilidad de sacarle un punto de habilidad: naranja (siempre), amarillo, verde " ..
    "(rara vez) o gris (nunca). Haz clic en una para ver sus detalles."
  L["Gives"] = "Resultado"
  L["The Enchanting skill it takes to disenchant, when that's more than having it, then whether the item binds on " ..
    "pickup (BoP) or on equip (BoE): green when one of your characters can disenchant it. Select the recipe for " ..
    "who. In this view Stock and Conf are for the main material it disenchants into."] =
    "La habilidad de Encantamiento que pide desencantarlo, cuando es más que tenerla, y luego si el objeto se liga " ..
    "al recogerlo (BoP) o al equiparlo (BoE): en verde cuando uno de tus personajes puede desencantarlo. Selecciona " ..
    "la receta para ver quién. En esta vista Stock y Conf son del material principal que da al desencantarlo."
  L["Skill"] = "Habilidad"
  L["\"known\", or where to learn it and the skill that takes: trainer 40, pattern 15. A book: your skill is enough " ..
    "to learn it from its trainer (dim: not yet). A coin: its pattern was on the auction house in %s's " ..
    "last full scan (dim: only seen before). With Known by my characters, who knows it."] =
    "\"conocida\", o dónde aprenderla y la habilidad que pide: instructor 40, receta 15. Un libro: tu habilidad " ..
    "basta para aprenderla de su instructor (atenuado: aún no). Una moneda: su receta estaba en la casa de subastas " ..
    "en el último escaneo completo de %s (atenuada: solo se vio antes). Con De mis personajes, quién la " ..
    "conoce."
  L["Cost"] = "Coste"
  L["Buy for"] = "Comprar por"
  L["What the materials cost: auction materials from the cheapest auctions seen, vendor materials at the vendor's " ..
    "price."] =
    "Lo que cuestan los materiales: los de subasta según las subastas más baratas vistas, los de vendedor a su precio."
  L["Sells for"] = "Venta"
  L["What the crafted items sell for, after the auction house's cut. Red v: a vendor pays more. Red ^: over %s%% " ..
    "above what it usually sells for (with %s). (vendor): counted as sold to a vendor. (DE): disenchanted, " ..
    "and its materials sold."] =
    "Lo que se sacan los objetos fabricados, tras la comisión de la casa de subastas. v rojo: un vendedor paga más. " ..
    "^ rojo: más de un %s%% por encima de lo que suele venderse (con %s). (vendedor): contado como vendido a " ..
    "un vendedor. (des.): desencantado, y sus materiales vendidos."
  L["Favorite star"] = "Estrella de favorita"
  L["Conf (how sure the profit is)"] = "Conf (lo seguro que es el beneficio)"
  L["% (margin)"] = "% (margen)"
  L["Gives (Disenchant from the AH)"] = "Resultado (Desencantar de la subasta)"
  -- The views
  L["View"] = "Vista"
  L["View: %s"] = "Vista: %s"
  L["Disenchant (crafted)"] = "Desencantar (fabricado)"
  L["Disenchant from the AH"] = "Desencantar de la subasta"
  L["What the window lists. What to do: the best way to make gold now, of all the others price. Crafts: " ..
    "recipes by profit. Cooldowns: the recipes with a cooldown, by profit a day. " ..
    "Disenchant (crafted): the crafts, each disenchanted and its materials sold. Disenchant from the AH: gear on " ..
    "the auction house worth more disenchanted than it costs (for enchanters). Resell: recipes vendors sell that " ..
    "the auction house pays more for. Flow: your jobs, what is left to buy, make and sell of what you set out to, and " ..
    "what you sold and what it really cost."] =
    "Lo que muestra la ventana. Qué hacer: la mejor forma de ganar oro ahora, de todo lo que calculan las demás. " ..
    "Fabricaciones: recetas por beneficio. Reutilización: las recetas con tiempo de " ..
    "reutilización, por beneficio al día. Desencantar (fabricado): las fabricaciones, cada una desencantada y sus " ..
    "materiales vendidos. Desencantar de la subasta: equipo de la casa de subastas que vale más desencantado de lo " ..
    "que cuesta (para encantadores). Reventa: recetas que venden los vendedores y por las que la casa de subastas " ..
    "paga más. Flujo: tus encargos, lo que falta por comprar, fabricar y vender de lo que te propusiste, y lo que " ..
    "vendiste y lo que de verdad costó."
  -- The What to do view
  L["Goal: safest"] = "Objetivo: más segura"
  L["Goal: balanced"] = "Objetivo: equilibrado"
  L["Goal: most profit"] = "Objetivo: más beneficio"
  L["A vendor always buys it."] = "Un vendedor siempre lo compra."
  L["Chance it sells at the price counted: %d%%, a guess."] =
    "Probabilidad de venderse al precio contado: %d%%, una estimación."
  L["Chance it sells at the price counted: %d%%."] = "Probabilidad de venderse al precio contado: %d%%."
  L["If it does, you make %s."] = "Si se vende, ganas %s."
  L["If not, listed again for less it still leaves about %s."] =
    "Si no, puesto otra vez por menos aún deja unos %s."
  L["If not, you lose about %s, listed again for less or sold to a vendor."] =
    "Si no, pierdes unos %s, puesto otra vez por menos o vendido a un vendedor."
  L["%s on average"] = "%s de media"
  L["%s in all"] = "%s en total"
  L["Mail to %s"] = "Envía por correo a %s"
  L["What to do: on %s"] = "Qué hacer: con %s"
  L["Then, on %s"] = "Después, con %s"
  L["Buy at the auction house"] = "Compra en la subasta"
  L["Buy from vendors"] = "Compra a vendedores"
  L["(included)"] = "(incluido)"
  L["Craft with %s"] = "Fabrica con %s"
  L["Only if its cooldown is ready: it isn't known for this character."] =
    "Solo si su tiempo de reutilización está listo: no se sabe el de este personaje."
  L["Disenchant with %s"] = "Desencanta con %s"
  L["%s, for %s on average. If you get less, buy the rest."] = "%s, para %s de media. Si sale menos, compra el resto."
  L["Buy from a vendor"] = "Compra a un vendedor"
  L["In stock on %d of your %d visits."] = "La tenía en %d de tus %d visitas."
  L["You haven't visited this vendor yet: it may not have it."] =
    "Aún no has visitado a este vendedor: puede que no la tenga."
  L["Counted at a %d%% chance that the vendor has it."] = "Contado con un %d%% de probabilidad de que el vendedor la tenga."
  L["%s: %s a day over the region."] = "%s: %s al día en la región."
  L["About %s sell a day, %d listed now."] = "Se venden unos %s al día y hay %d a la venta."
  L["What it gives on average, mostly %s."] = "Lo que da de media, sobre todo %s."
  L["List each at about %s."] = "Pon cada uno a unos %s."
  L["List each just under the lowest auction, %s now."] =
    "Pon cada uno justo por debajo de la subasta más barata, ahora %s."
  L["Counted at %s each: today's price may not last. Unsold, list it again at about that."] =
    "Contado a %s cada uno: el precio de hoy puede no durar. Si no se vende, vuelve a ponerlo a más o menos ese precio."
  L["Counted at its usual price: today's is over it."] =
    "Contado a su precio habitual: el de hoy está por encima."
  L["Sell to a vendor"] = "Vende a un vendedor"
  L["Sell at the auction house"] = "Vende en la subasta"
  L["What to do"] = "Qué hacer"
  L["Hide it from What to do"] = "Ocultarla de Qué hacer"
  L["Have it back in What to do"] = "Recuperarla en Qué hacer"
  L["Hidden: %d"] = "Ocultas: %d"
  L["Watch list"] = "Vigilancia"
  L["watch"] = "vigilancia"
  L["A list in %s of the materials for what your characters craft, each with the most to pay for it so that a recipe " ..
    "pays, by the Characters, Goal and filters chosen here. Search it whenever you are at the auction house: only what is " ..
    "cheap enough comes out. Make it again every day or so, as the limits follow what the crafts sell for."] =
    "Una lista en %s con los materiales de lo que fabrican tus personajes, cada uno con lo máximo que pagar por él para " ..
    "que una receta compense, según los Personajes, el Objetivo y los filtros elegidos aquí. Búscala siempre que estés en la casa " ..
    "de subastas: solo sale lo que está lo bastante barato. Hazla de nuevo cada día o así, pues los límites siguen el " ..
    "precio al que se vende lo fabricado."
  L["%s: up to %s, cheap enough now at %s (%s)"] = "%s: hasta %s, ya compensa a %s (%s)"
  L["%s: up to %s, now %s (%s)"] = "%s: hasta %s, ahora %s (%s)"
  L["Nothing to watch: no recipe would pay at the lowest prices of the last days, with these choices."] =
    "Nada que vigilar: ninguna receta compensaría a los precios más bajos de los últimos días, con estas opciones."
  L["%s list \"%s\": %d materials, each with the most to pay for it."] =
    "Lista de %s \"%s\": %d materiales, cada uno con lo máximo que pagar por él."
  L["Search it at the auction house: only those cheap enough for their recipe to pay come out. Then look here again, at " ..
    "the new prices, before you buy."] =
    "Búscala en la casa de subastas: solo salen los que están lo bastante baratos para que su receta compense. Luego vuelve a mirar " ..
    "aquí, con los precios nuevos, antes de comprar."
  L["What you hid: the green tick has one back"] = "Lo que ocultaste: la marca verde la recupera"
  L["Everything you hid, whatever your filters."] = "Todo lo que ocultaste, sean cuales sean tus filtros."
  L["Not in the list now"] = "Ahora no saldría"
  L["You hid it. It wouldn't be in the list now anyway: it doesn't pay or can't be done now, or your filters leave it out."] =
    "La ocultaste. Ahora no saldría de todos modos: no renta o no se puede hacer, o la quitan tus filtros."
  L["Nothing to lose but the time."] = "No pierdes nada más que el tiempo."
  L["Sold to a vendor."] = "Vendido a un vendedor."
  L["%.1f at the auction house, the rest to a vendor."] = "%.1f en la casa de subastas, el resto a un vendedor."
  L["Coins"] = "Monedas"
  L["What %s gives there"] = "Lo que dan %s allí"
  L["Measured from the %s you have looted there: corpses, nodes and fishing. An item you got fewer than 3 " ..
    "times counts at a vendor's price: luck isn't a wage. What you do now weighs more than what you did " ..
    "hours ago."] =
    "Medido con los %s que has saqueado allí: cadáveres, vetas, plantas y pesca. Un objeto que te salió " ..
    "menos de 3 veces cuenta al precio de un vendedor: la suerte no es un sueldo. Lo que haces ahora pesa " ..
    "más que lo de hace horas."
  L["A vendor pays"] = "Un vendedor paga"
  L["Learn the recipe"] = "Aprende la receta"
  L["%s, from %s."] = "%s, de %s."
  L["%s, from a vendor."] = "%s, de un vendedor."
  L["%s, from the auction house."] = "%s, de la casa de subastas."
  L["From a trainer."] = "De un instructor."
  L["The vendor rarely has it"] = "El vendedor casi nunca lo tiene"
  L["You've never seen the vendor have it"] = "Nunca has visto que el vendedor lo tenga"
  L["No sales data says it sells"] = "Ningún dato de ventas dice que se venda"
  L["It sells slowly or seldom"] = "Se vende despacio o pocas veces"
  L["It hardly ever paid on the days before"] = "Los días anteriores casi nunca daba dinero"
  L["It shares its cooldown with %s, which is ranked above: make only one of them."] =
    "Comparte el tiempo de reutilización con %s, que está más arriba: haz solo una de las dos."
  L["In the region it sells for far less"] = "En la región se vende por mucho menos"
  L["%s: over the region, one sells for %s on average."] = "%s: en la región, cada uno se vende de media por %s."
  L["It would have paid on %d of the last %d days scanned."] = "Habría dado dinero en %d de los últimos %d días escaneados."
  L["You have %d listed or sold today: this batch counts them in what sells in a day."] =
    "Tienes %d a la venta o vendidos hoy: este lote los cuenta en lo que se vende en un día."
  L["Leaves little for what it risks"] = "Deja poco para lo que arriesga"
  L["A small drop in its price would lose gold"] = "Si su precio baja un poco, pierde oro"
  L["Nothing solid to do now"] = "Nada seguro que hacer ahora"
  L["Doubtful: %s"] = "Dudoso: %s"
  L["%d doubtful, at the end."] = "%d dudosas, al final."
  L["Convert with %s"] = "Convierte con %s"
  L["%s, by using them."] = "%s, usándolas."
  L["Loot in %s"] = "Saquea en %s"
  L["Sell what it gives"] = "Vende lo que dé"
  L["Each at the auction house or to a vendor, whichever leaves more."] =
    "Cada cosa en la casa de subastas o a un vendedor, lo que más deje."
  L["Take it from your bags"] = "Sácalo de tus bolsas"
  L["The vendor keeps few: there may be none."] = "El vendedor tiene pocos: puede que no quede ninguno."
  L["All those cheaper than your price: one left would sell before yours."] =
    "Todas las más baratas que tu precio: una que quede se vendería antes que las tuyas."
  L["Seen %s ago."] = "Vistas hace %s."
  L["converted"] = "convertido"
  L["from %s of looting there"] = "con %s de saqueo allí"
  L["Learn, craft"] = "Aprender, fabr."
  L["Buy, relist"] = "Comprar, resubastar"
  L["Buy, sell to a vendor"] = "Comprar, a un vendedor"
  L["Buy, convert"] = "Comprar, convertir"
  L["Sell yours"] = "Vender lo tuyo"
  L["Farm"] = "Farmear"
  L["Raise, craft"] = "Subir, fabricar"
  L["Worth raising a profession or getting the recipe for"] = "Por lo que compensa subir una profesión o conseguir la receta"
  L["Get the recipe"] = "Conseguir la receta"
  L["Vendor: %s. What it costs isn't counted: it isn't gold, or isn't known."] =
    "Vendedor: %s. No se cuenta lo que cuesta: no es oro, o no se sabe."
  L["%d more under your limits in Filters; the best leaves %s"] = "%d más quedan fuera por tus límites en Filtros; la mejor deja %s"
  L["Professions to raise"] = "Profesiones que subir"
  L["List, under the best one, up to 5 recipes that would leave the most each day if you raised the profession, or " ..
    "got the recipe from a vendor that doesn't take gold for it or whose price isn't known: at least 1 gold a day, sold as " ..
    "it sells now. What that costs isn't counted."] =
    "Muestra, debajo de la mejor, hasta 5 recetas que más dejarían al día si subieras la profesión, o consiguieras la receta " ..
    "de un vendedor que no la cobra en oro o cuyo precio no se sabe: al menos 1 de oro al día, vendiéndose como ahora. No " ..
    "cuenta lo que eso cuesta."
  L["Profit each time"] = "Beneficio cada vez"
  L["A day, on average"] = "Al día, de media"
  L["Raise %s to %d"] = "Sube %s a %d"
  L["%d now"] = "ahora %d"
  L["What raising it costs isn't counted. A high skill also asks for a character level."] =
    "No cuenta lo que cuesta subirla. Una habilidad alta también pide un nivel de personaje."
  L["Bid, resell"] = "Pujar, revender"
  L["Bid at the auction house"] = "Puja en la casa de subastas"
  L["Counted at a %d%% chance that nobody outbids you: if they do, the mail brings your gold back."] =
    "Contado con un %d%% de probabilidad de que nadie puje más: si lo hacen, el correo te devuelve el oro."
  L["Auctions to bid on"] = "Subastas en las que pujar"
  L["Recommend bids far under what a vendor pays or the item usually sells for. They come from a full scan of the " ..
    "last 2 hours; if somebody bids more, the mail brings your gold back."] =
    "Recomienda pujas muy por debajo de lo que paga un vendedor o de lo que suele costar el objeto. Salen de un " ..
    "escaneo completo de las últimas 2 horas; si alguien puja más, el correo te devuelve el oro."
  L["Craft: make it and sell it. Craft, disenchant: make it, disenchant it and sell the materials. Buy, " ..
    "disenchant: the same with gear from the auction house. Buy, resell: a recipe or goods from a vendor, " ..
    "sold at the auction house. Learn, craft: a recipe to learn, whose first batch pays for it. Buy, relist: " ..
    "auctions far under the next one and the usual price. Buy, sell to a vendor: auctions under what a vendor " ..
    "pays. Bid, resell: an auction whose next bid is far under what the item brings. Buy, convert: essences " ..
    "turned into others. Sell yours: what your bags hold. Farm: a zone to loot, by what it gave you before."] =
    "Fabricar: hacerlo y venderlo. Fabr., desenc.: hacerlo, desencantarlo y vender los materiales. " ..
    "Comprar, desenc.: lo mismo con equipo de la casa de subastas. Comprar, revender: una receta o un " ..
    "artículo de un vendedor, vendido en la casa de subastas. Aprender, fabr.: una receta que aprender, " ..
    "cuyo primer lote ya la paga. Comprar, resubastar: subastas muy por debajo de la siguiente y del precio " ..
    "habitual. Comprar, a un vendedor: subastas por debajo de lo que paga un vendedor. Pujar, revender: una " ..
    "subasta cuya siguiente puja está muy por debajo de lo que deja el objeto. Comprar, convertir: esencias " ..
    "convertidas en otras. Vender lo tuyo: lo que llevas en las bolsas. Farmear: una zona que saquear, según " ..
    "lo que ya te dio."
  L["Half of my gold"] = "La mitad de mi oro"
  L["A quarter of my gold"] = "Un cuarto de mi oro"
  L["The most gold to put in one of them, never more than this character has. A batch that costs more is cut " ..
    "to what this buys. With a quarter of your gold, one that goes wrong costs you little."] =
    "El oro máximo que poner en una de ellas, nunca más del que tiene este personaje. Un lote que cuesta más " ..
    "se recorta a lo que esto compra. Con un cuarto de tu oro, una que salga mal te cuesta poco."
  L["Vendor goods to resell"] = "Artículos de vendedor"
  L["Recommend recipes and other goods to buy from vendors and sell at the auction house."] =
    "Recomienda recetas y otros artículos que comprar a vendedores y vender en la casa de subastas."
  L["Recipes to learn"] = "Recetas que aprender"
  L["Recommend recipes you could learn now, from a trainer or a pattern on sale, when the first batch also " ..
    "pays for learning them. With all your characters, the others' too."] =
    "Recomienda recetas que podrías aprender ya, de un instructor o de un patrón a la venta, cuando el " ..
    "primer lote paga también lo que cuesta aprenderlas. Con todos tus personajes, también las de los demás."
  L["Auctions to resell"] = "Subastas para revender"
  L["Recommend auctions far under the next one and the usual price, to list again, and those under what a " ..
    "vendor pays. The first ones need a full scan of the last 6 hours: only it sees every auction."] =
    "Recomienda subastas muy por debajo de la siguiente y del precio habitual, para volver a ponerlas a la " ..
    "venta, y las que están por debajo de lo que paga un vendedor. Las primeras necesitan un escaneo " ..
    "completo de las últimas 6 horas: solo él ve todas las subastas."
  L["Essences to convert"] = "Esencias que convertir"
  L["Recommend turning lesser essences into greater ones, or the other way round, when that sells for more. " ..
    "It takes no profession."] =
    "Recomienda convertir esencias inferiores en superiores, o al revés, cuando así se venden por más. No " ..
    "hace falta ninguna profesión."
  L["What is in your bags"] = "Lo que llevas en las bolsas"
  L["Recommend selling what your bags hold that isn't bound, when the auction house pays more than a vendor. " ..
    "With all your characters, also what the others carried when you logged out of them."] =
    "Recomienda vender lo que llevas en las bolsas y no está ligado, cuando la casa de subastas paga más que " ..
    "un vendedor. Con todos tus personajes, también lo que llevaban los demás cuando saliste de ellos."
  L["Zones to farm"] = "Zonas para farmear"
  L["Recommend looting where it paid you best, per hour and at today's prices. TiboCraftProfit counts what " ..
    "you loot; a zone is listed from half an hour of it on."] =
    "Recomienda saquear donde más te ha rendido, por hora y a los precios de hoy. TiboCraftProfit cuenta lo " ..
    "que saqueas; una zona sale a partir de media hora de saqueo."
  L["What you hid"] = "Lo que ocultaste"
  L["The cross at a row's end hides it, on every character. This lists all you hid, whatever your filters; the " ..
    "green tick there has one back. Click again for the list."] =
    "La cruz al final de una fila la oculta, en todos tus personajes. Esto muestra todo lo que ocultaste, sean " ..
    "cuales sean tus filtros; la marca verde la recupera. Otro clic vuelve a la lista."
  L["What pays best now, in one ranking: crafts, recipes to learn, gear to disenchant, vendor goods and " ..
    "auctions to resell, essences to convert, what your bags hold and zones to farm. Nothing here pays under " ..
    "this Goal and Most to spend."] =
    "Lo que más compensa ahora, en una sola clasificación: fabricaciones, recetas que aprender, equipo que " ..
    "desencantar, artículos de vendedor y subastas que revender, esencias que convertir, lo que llevas en " ..
    "las bolsas y zonas para farmear. Nada compensa con este Objetivo y este Gasto máximo."
  L["%d hidden by you."] = "%d ocultas por ti."
  L["Craft"] = "Fabricar"
  L["Craft, disenchant"] = "Fabr., desenc."
  L["Buy, disenchant"] = "Comprar, desenc."
  L["Buy, resell"] = "Comprar, revender"
  L["What to make or buy. The best one is on top, whatever the list is sorted by. Click one for its steps."] =
    "Qué fabricar o comprar. La mejor está arriba, se ordene como se ordene la lista. Haz clic en una para " ..
    "ver sus pasos."
  L["How"] = "Cómo"
  L["Who"] = "Quién"
  L["Which of your characters take part, in order: each one buys what its crafts take, makes its part and " ..
    "mails it to the next. Point at a row for what each one does."] =
    "Qué personajes participan, en orden: cada uno compra lo que piden sus fabricaciones, hace su parte y se la " ..
    "envía por correo al siguiente. Pasa el ratón por una fila para ver qué hace cada uno."
  L["What you spend to do it once: the whole batch's materials, or the item you buy."] =
    "Lo que gastas para hacerlo una vez: los materiales de todo el lote, o el objeto que compras."
  L["Total profit"] = "Benef. total"
  L["The profit of the whole batch if all of it sells, after the auction house's cut and the materials. A " ..
    "price well over the usual counts as the usual one."] =
    "El beneficio del lote entero si se vende todo, tras la comisión de la subasta y los materiales. Un precio muy por encima del " ..
    "habitual cuenta como el habitual."
  L["On average"] = "De media"
  L["What it leaves on average: the profit if it sells and the loss if it doesn't, each by its chance. " ..
    "Sorted with your time counted, at the least gold an hour in Filters."] =
    "Lo que deja de media: el beneficio si se vende y la pérdida si no, cada uno por su probabilidad. Se ordena " ..
    "contando tu tiempo, al oro mínimo por hora de Filtros."
  L["Total profit as a share of the cost, what Least profit, % in Filters asks for. It can be less " ..
    "than in Crafts or Disenchant: here it's the whole batch's, whose last crafts pay dearer materials, and a price " ..
    "over the usual counts as the usual one."] =
    "El beneficio total como parte del coste, lo que pide Beneficio mín., % en Filtros. Puede ser menor que en " ..
    "Fabricaciones o Desencantar: aquí es el del lote entero, cuyas últimas fabricaciones pagan materiales más " ..
    "caros, y un precio por encima del habitual cuenta como el habitual."
  L["What it leaves on average for each hour it takes: the crafts " ..
    "or the trip, and 2 minutes for each character in it to buy, mail and list."] =
    "Lo que deja de media por cada hora que lleva: las " ..
    "fabricaciones o el viaje, y 2 minutos por cada personaje que participa para comprar, enviar y poner a la venta."
  L["%d gold"] = "%d de oro"
  L["%d silver"] = "%d de plata"
  L["%d minutes"] = "%d minutos"
  L["Any"] = "Sin límite"
  L["Crafts to sell"] = "Fabricar para vender"
  L["Recommend making things to sell them as they are."] = "Recomienda fabricar cosas para venderlas tal cual."
  L["Crafts to disenchant"] = "Fabricar para desencantar"
  L["Recommend making gear to disenchant it and sell the materials."] =
    "Recomienda fabricar equipo para desencantarlo y vender los materiales."
  L["Gear to buy and disenchant"] = "Comprar equipo y desencantar"
  L["Recommend auctions to buy, disenchant and sell the materials."] =
    "Recomienda subastas que comprar para desencantar y vender los materiales."
  L["Least gold an hour"] = "Mínimo de oro/h"
  L["What an hour of yours is worth. Anything that makes less an hour is left out, and the rest is ranked by " ..
    "what it leaves once your time is paid at this. The time is the crafts' or the trip's (15 minutes while it " ..
    "isn't known), and 2 minutes for each character in it to buy, mail and list."] =
    "Lo que vale una hora tuya. Lo que da menos por hora no sale, y el resto se ordena por lo que deja una vez " ..
    "pagado tu tiempo a este precio. El tiempo es el de fabricar o el del viaje (15 minutos mientras no se " ..
    "sepa), y 2 minutos por cada personaje que participa para comprar, enviar y poner a la venta."
  L["Longest time"] = "Tiempo máximo"
  L["A batch is cut to about this much crafting, and a vendor whose trip takes longer is left out."] =
    "Un lote se recorta a más o menos este tiempo de fabricación, y un vendedor cuyo viaje lleva más no sale."
  L["Least average profit"] = "Media mínima"
  L["Leaves out what makes less than this in the On average column: what you'd expect to make, counting the " ..
    "chance that it doesn't sell. 10g if it sells, at 50%, and 2g lost if not: 4g on average."] =
    "Quita lo que deja menos que esto en la columna De media: lo que esperas ganar contando con que puede no " ..
    "venderse. 10 de oro si se vende, al 50%, y 2 perdidos si no: 4 de media."
  L["Least profit, %"] = "Beneficio mín., %"
  L["Leaves out what makes less than this on what it costs, if all of it sells: at 20%, each gold spent has to " ..
    "bring back 1g 20s. A batch is cut to as many crafts as still make it."] =
    "Quita lo que deja menos que esto sobre lo que cuesta, si se vende todo: con 20%, cada moneda de oro gastada " ..
    "tiene que volver como 1 de oro y 20 de plata. Un lote se recorta a las fabricaciones que aún lo dejan."
  L["Least Confidence"] = "Confianza mínima"
  L["Leaves out what has a lower Confidence (Conf), 0 to 10. Goal: safest always asks for 7."] =
    "Quita lo que tiene una Confianza (Conf) menor, de 0 a 10. Objetivo: más segura siempre pide 7."
  L["%d left out by the limits in Filters."] = "%d fuera por los límites de Filtros."
  L["Confidence, 0 to 10: how far to trust this profit. ?: a guess, nothing says how it sells."] =
    "Confianza, de 0 a 10: cuánto fiarse de este beneficio. ?: una estimación, nada dice cómo se vende."
  L["How long the crafts take, or the trip to the vendor. The auction house and the mail aren't counted."] =
    "Lo que tardan las fabricaciones, o el viaje hasta el vendedor. La casa de subastas y el correo no se " ..
    "cuentan."
  L["This character"] = "Este personaje"
  L["All my characters"] = "Todos mis personajes"
  L["Any cost"] = "Cualquier coste"
  L["Up to %d gold"] = "Hasta %d de oro"
  L["Characters"] = "Personajes"
  L["This character: what it can do alone. All my characters: also what the others on this realm and faction " ..
    "know (each one is added when you log in on it), one making the materials of another's craft and mailing " ..
    "them. All of it is priced with this character's Legacy perks and gold, so it's approximate."] =
    "Este personaje: lo que puede hacer solo. Todos mis personajes: también lo que saben los demás de este " ..
    "reino y facción (cada uno se añade cuando entras con él), haciendo uno los materiales de lo que fabrica " ..
    "otro y enviándoselos por correo. Todo se calcula con las ventajas Legacy y el oro de este personaje, así " ..
    "que es aproximado."
  L["Goal"] = "Objetivo"
  L["How much risk to take. Safest: only what sales data says sells, counted at a price it has held on 3 days in " ..
    "4, a tenth of a day's sales at most and a quarter of your gold in each item. Balanced: counted at its usual " ..
    "price, a quarter of a day's sales and half of your gold. Most profit: at today's price up to a quarter over " ..
    "the usual one, half of a day's sales and all of your gold, what sells slowly too. No goal lists what doesn't " ..
    "pay on average as advice."] =
    "Cuánto arriesgar. Más segura: solo lo que los datos de ventas dicen que se vende, contado a un precio que ha " ..
    "aguantado 3 días de cada 4, como mucho la décima parte de lo que se vende en un día y un cuarto de tu oro en " ..
    "cada objeto. Equilibrado: contado a su precio habitual, la cuarta parte de lo que se vende en un día y la mitad " ..
    "de tu oro. Más beneficio: al precio de hoy, hasta un cuarto por encima del habitual, la mitad de lo que se vende " ..
    "en un día y todo tu oro, también lo que se vende despacio. Ningún objetivo aconseja lo que de media no compensa."
  L["Most to spend"] = "Gasto máximo"
  L["The best now"] = "La mejor ahora"
  L["Your plan: do all of these, %s with the deposits"] = "Tu plan: haz todo esto, %s con los depósitos"
  L["Also pays, outside the plan"] = "También compensa, fuera del plan"
  L["The plan: %d things your gold pays for together, about %s on average in %s of crafting."] =
    "El plan: %d cosas que tu oro paga juntas, unos %s de media en %s de fabricación."
  L["Then"] = "Después"
  L["Nothing is safe enough now: sales data has to say it sells. Try Goal: balanced."] =
    "Nada es lo bastante seguro ahora: los datos de ventas tienen que decir que se vende. Prueba Objetivo: " ..
    "equilibrado."
  L["Nothing pays now with these choices."] = "Nada compensa ahora con estas opciones."
  L["%d ways to make gold now, the best on top."] = "%d formas de ganar oro ahora, la mejor arriba."
  L["%d are guesses (?): no sales data for them."] =
    "%d son estimaciones (?): no hay datos de sus ventas."
  L["%d left out: their cooldown isn't ready."] =
    "%d fuera de la lista: su tiempo de reutilización no está listo."
  -- The Cooldowns view
  L["Cooldowns"] = "Reutilización"
  L["Cooldown"] = "Reutilización"
  L["A day"] = "Al día"
  L["A recipe with a cooldown: it can be made once each time the cooldown is over. The ones in gold can all " ..
    "be made, each time their cooldown allows, for the most a day; the grey ones would use a cooldown one in gold " ..
    "uses, or make no profit. Point at one for why, click it for its details."] =
    "Una receta con tiempo de reutilización: se puede hacer una vez cada vez que el tiempo acaba. Las de dorado " ..
    "se pueden hacer todas, cada vez que su tiempo lo permite, para ganar lo máximo al día; las grises gastarían " ..
    "un tiempo que usa una dorada, o no dan beneficio. Pasa el ratón por una para saber por qué, haz clic para " ..
    "ver sus detalles."
  L["%s: make one, they share the cooldown"] = "%s: haz una, comparten el tiempo de reutilización"
  L["Its own cooldown: make every one that pays"] = "Tiempo propio: haz todas las que dan beneficio"
  -- The shared cooldowns' names in the client (Data/Recipes.lua's ns.CooldownGroups)
  L["Transmute - Alchemy"] = "Transmutación - Alquimia"
  L["Camping Feature"] = "Campamento"
  L["How long until it can be made again, from the game's data."] =
    "Cuánto falta para poder hacerla otra vez, según los datos del juego."
  L["What the materials of one craft cost."] = "Lo que cuestan los materiales de una fabricación."
  L["What one craft sells for, after the auction house's cut."] =
    "Por cuánto se vende una fabricación, tras la comisión de la casa de subastas."
  L["What one craft makes: what it sells for less its materials."] =
    "Lo que gana una fabricación: lo que se vende menos sus materiales."
  L["One craft's profit for each day of its cooldown: what it makes a day if you make it every time the " ..
    "cooldown allows and sell all of it. Gold: the ones to make together, the best of each shared cooldown and " ..
    "each of its own that pays; grey: the others you know."] =
    "El beneficio de una fabricación por cada día de su tiempo de reutilización: lo que gana al día si la haces " ..
    "cada vez que el tiempo lo permite y lo vendes todo. Dorado: las que hacer juntas, la mejor de cada tiempo " ..
    "compartido y cada una de tiempo propio que da beneficio; gris: las demás que conoces."
  L["No recipe with a cooldown under this Filter and Profession: transmutes, Mooncloth and a few others have " ..
    "one. Known + available or All recipes also list the ones you could learn."] =
    "Ninguna receta con tiempo de reutilización con este Filtro y Profesión: las transmutaciones, la tela lunar y " ..
    "unas pocas más tienen uno. Disponibles o Todas las recetas muestran también las que podrías aprender."
  L["%d recipes with a cooldown, one craft each, by profit a day of cooldown."] =
    "%d recetas con tiempo de reutilización, una fabricación cada una, por beneficio al día de reutilización."
  L["Making the %d in gold, each time its cooldown allows: %s a day."] =
    "Haciendo las %d de dorado, cada vez que su tiempo lo permite: %s al día."
  L["In gold: make it each time its cooldown allows, alongside the others in gold."] =
    "Dorado: hazla cada vez que su tiempo lo permita, junto a las demás doradas."
  L["Grey: not worth its cooldown, it makes no profit at today's prices."] =
    "Gris: no merece su tiempo de reutilización, no da beneficio a los precios de hoy."
  L["Grey: no price yet for it or its materials, so nothing says it pays."] =
    "Gris: aún no hay precio para ella o sus materiales, así que nada dice que compense."
  L["Grey: %s pays more for the same cooldown."] = "Gris: %s rinde más con el mismo tiempo de reutilización."
  L["Enchanting (Disenchant)"] = "Encantamiento (Desencantar)"
  L["Flow"] = "Flujo"
  L["Sold"] = "Vendidos"
  L["Sold for"] = "Vendido por"
  L["What you sold or still have. Click one for its details and what you can do with it; with the auction house " ..
    "open, it's searched there too."] =
    "Lo que vendiste o aún tienes. Haz clic en uno para ver sus detalles y lo que puedes hacer con él; con la casa " ..
    "de subastas abierta, también se busca allí."
  L["How many sold in the period, on the auction house or to vendors."] =
    "Cuántos se vendieron en el periodo, en la casa de subastas o a vendedores."
  L["What they sold for, after the auction house's cut."] =
    "Por cuánto se vendieron, tras la comisión de la casa de subastas."
  L["Have"] = "Tienes"
  L["How many you have: not sold yet, nor written off. Sorts by what they cost in all, so what holds the most gold " ..
    "comes first."] =
    "Cuántos tienes: aún sin vender ni dar de baja. Ordena por lo que costaron en total, así que lo que más oro " ..
    "guarda va primero."
  L["Cost each"] = "Coste c/u"
  L["What one of them cost, on average: what you paid, or what its materials cost when you crafted it. ~: part of " ..
    "it is an estimate (materials not seen bought count at their price when you crafted)."] =
    "Lo que costó uno, de media: lo que pagaste, o lo que costaron sus materiales cuando lo fabricaste. ~: parte es " ..
    "una estimación (los materiales que no se vio comprar cuentan a su precio de cuando fabricaste)."
  L["Today each"] = "Hoy c/u"
  L["What one sells for at today's lowest auction, before the auction house's cut."] =
    "Por cuánto se vende uno a la subasta más baja de hoy, antes de la comisión de la casa de subastas."
  L["Margin"] = "Margen"
  L["What one makes sold today, after the cut, as a share of what it cost on average. Green: a gain. Red: a loss."] =
    "Lo que deja uno vendido hoy, tras la comisión, como parte de lo que costó de media. Verde: una ganancia. Rojo: " ..
    "una pérdida."
  L["Min. price"] = "Precio mín."
  L["The lowest price to list one at that gets back, after the auction house's cut, what it cost on average."] =
    "El precio más bajo al que poner uno que recupera, tras la comisión de la casa de subastas, lo que costó de media."
  L["Last sold"] = "Últ. venta"
  L["What one went for, before the cut, when one last sold on the auction house since recording began. When: in " ..
    "its details."] =
    "Por cuánto se fue uno, antes de la comisión, la última vez que se vendió en la casa de subastas desde que " ..
    "empezó el registro. Cuándo: en sus detalles."
  L["Last returned"] = "Sin vender"
  L["What one was listed at when an auction of it last came back unsold (expired or cancelled) since recording " ..
    "began. When: in its details."] =
    "A cuánto estaba puesto uno la última vez que una subasta suya volvió sin venderse (caducada o cancelada) desde " ..
    "que empezó el registro. Cuándo: en sus detalles."
  L["What the ones sold in the period made, in all or each: what they sold for after the cut, less what they cost, " ..
    "oldest first. ?: no cost known: sold without being bought or made since recording began. Deposits lost and " ..
    "what was written off, and whether part of the cost is an estimate: in its details."] =
    "Lo que dejaron los vendidos en el periodo, en total o c/u: por cuánto se vendieron tras la comisión, menos lo que " ..
    "costaron, los más antiguos primero. ?: coste desconocido: vendido sin haberse comprado ni hecho desde que " ..
    "empezó el registro. Depósitos perdidos y lo dado de baja, y si parte del coste es una estimación: en sus " ..
    "detalles."
  L["Bought or sold (as %s logged it) but not in the flow: no recipe or disenchant uses it, or you took it out. " ..
    "Right-click one to put it in."] =
    "Comprado o vendido (según lo registró %s) pero fuera del flujo: ninguna receta ni desencantamiento lo usa, o lo " ..
    "sacaste tú. Haz clic derecho en uno para meterlo."
  L["Why"] = "Por qué"
  L["Not used: no recipe or disenchant uses it. Taken out: you took it out of the flow."] =
    "Sin uso: ninguna receta ni desencantamiento lo usa. Sacado: lo sacaste tú del flujo."
  L["Bought"] = "Comprados"
  L["How many you bought in the period."] = "Cuántos compraste en el periodo."
  L["Spent"] = "Gastado"
  L["What you paid for them."] = "Lo que pagaste por ellos."
  L["How many sold in the period."] = "Cuántos se vendieron en el periodo."
  L["All time"] = "Todo"
  L["Last 7 days"] = "Últimos 7 días"
  L["Last 30 days"] = "Últimos 30 días"
  L["Show: jobs"] = "Ver: encargos"
  L["Results: sold"] = "Resultados: vendidos"
  L["Results: in stock"] = "Resultados: en stock"
  L["Results: everything"] = "Resultados: todo"
  L["Results: not in the flow"] = "Resultados: fuera del flujo"
  L["Period"] = "Periodo"
  L["What Sold and Profit count, and the totals in the status bar: everything since recording began, or only the " ..
    "last 7 or 30 days. What you have, what it cost, today's prices and the last sale and return are always as " ..
    "they are now."] =
    "Lo que cuentan Vendidos y Beneficio, y los totales de la barra de estado: todo desde que empezó el registro, o " ..
    "solo los últimos 7 o 30 días. Lo que tienes, lo que costó, los precios de hoy y la última venta y devolución " ..
    "son siempre los de ahora."
  L["Jobs: what is left of what you set out to make, to buy, craft, mail and sell. Results: what each sale really " ..
    "made. Of them, Sold: those sold in the period. In stock: those you still have some of. Everything: " ..
    "both, and what lost a deposit or was written off. Not in the flow: what you bought or sold that the flow " ..
    "leaves out, and what you took out, to put it in."] =
    "Encargos: lo que falta de lo que te propusiste fabricar, por comprar, fabricar, enviar y vender. Resultados: lo " ..
    "que de verdad ganó cada venta. De ellos, Vendidos: los vendidos en el periodo. En stock: aquellos de los que aún te queda algo. " ..
    "Todo: ambos, y lo que perdió un depósito o se dio de baja. Fuera del flujo: lo que compraste o vendiste que el " ..
    "flujo deja fuera, y lo que sacaste tú, para meterlo."
  L["taken out of the flow"] = "sacado del flujo"
  L["not in the flow"] = "fuera del flujo"
  L["Sold, after the cut"] = "Vendidos, netos"
  L["%s logged it by its name only, so it can't be put in the flow from here."] =
    "%s lo registró solo por su nombre, así que no se puede meter en el flujo desde aquí."
  L["You took it out of the flow: its purchases and sales aren't counted, and it has no row. Put it in to count " ..
    "them again."] =
    "Lo sacaste del flujo: sus compras y ventas no cuentan, y no tiene fila. Mételo para volver a contarlas."
  L["No recipe or disenchant uses it, so the flow leaves it out. Put it in to count what it makes: what you buy " ..
    "of it goes into your stock at its price, and its sales take from that."] =
    "Ninguna receta ni desencantamiento lo usa, así que el flujo lo deja fuera. Mételo para contar lo que da: lo " ..
    "que compres entra en tu stock a su precio, y sus ventas salen de ahí."
  L["Not recording yet"] = "Aún sin registrar"
  L["%s isn't loaded"] = "%s no está cargado"
  L["Without it the flow sees no purchases, sales or deposits: only your crafts and disenchants are recorded, and " ..
    "nothing counts as sold. Install %s, or turn it back on in Settings, General."] =
    "Sin él el flujo no ve compras, ventas ni depósitos: solo se registran tus fabricaciones y desencantamientos, y " ..
    "nada cuenta como vendido. Instala %s, o vuelve a activarlo en Ajustes, General."
  L["Nothing sold in the last %d days"] = "Nada vendido en los últimos %d días"
  L["Nothing sold yet"] = "Aún no has vendido nada"
  L["Sales show here once you open their mail."] = "Las ventas aparecen aquí cuando abres su correo."
  L["What each sale really made, first in, first out. What you buy goes into your stock at its price; a craft " ..
    "passes its materials' cost on to what it makes, a disenchant to what it gives, and a sale takes the oldest " ..
    "first. Your characters on a realm share one stock, so mailing between them changes nothing.\n\n" ..
    "TiboCraftProfit records your crafts and disenchants (on every character it's loaded on); purchases, sales, " ..
    "deposits and returns come from %s, when you open the mail. Nothing from before recording began is counted." ..
    "\n\nRight-click an item to take it out of the flow (gear you wear, what you don't sell). Click it for its " ..
    "details, where you can also write off what left without a sale (traded, used, destroyed): it stops counting " ..
    "as stock, and its cost as lost. Results: not in the flow lists what you bought or sold that the flow leaves out, " ..
    "and what you took out: right-click one there to put it in.\n\nEach row is an item, its money for one of it " ..
    "but Profit (right-click its title for each one): what one cost you on average, what one sells for today, the lowest price not to lose, the last " ..
    "sale and return. The status bar sums up your stock and the period. Point at a column's title for what it " ..
    "means. Not counted: Cooking's extra items."] =
    "Lo que de verdad ganó cada venta, primero en entrar, primero en salir. Lo que compras entra en tu stock a su " ..
    "precio; una fabricación pasa el coste de sus materiales a lo que crea, un desencantamiento a lo que da, y una " ..
    "venta se lleva primero lo más antiguo. Tus personajes de un reino comparten un mismo stock, así que enviarse " ..
    "correo entre ellos no cambia nada.\n\nTiboCraftProfit registra tus fabricaciones y desencantamientos (en cada " ..
    "personaje en que está cargado); las compras, ventas, depósitos y devoluciones vienen de %s, al abrir el " ..
    "correo. No cuenta nada de antes de empezar a registrar.\n\nHaz clic derecho en un objeto para sacarlo del " ..
    "flujo (equipo que llevas, lo que no vendes). Haz clic en él para ver sus detalles, donde también puedes dar " ..
    "de baja lo que salió sin venderse (comerciado, usado, destruido): deja de contar como stock, y su coste " ..
    "cuenta como perdido. Resultados: fuera del flujo lista lo que compraste o vendiste que el flujo deja fuera, y lo que " ..
    "sacaste: haz clic derecho en uno allí para meterlo.\n\nCada fila es un objeto, su " ..
    "dinero por unidad salvo el beneficio (clic derecho en su título para verlo por unidad): lo que te costó uno de media, por cuánto se vende hoy, el precio más " ..
    "bajo para no perder, la última venta y devolución. La barra de estado resume tu stock y el periodo. Pasa el " ..
    "ratón por el título de una columna para ver qué significa. No se cuentan: los objetos extra de Cocina."
  L["Write off how many, oldest first? You have %d."] = "¿Cuántos dar de baja, los más antiguos primero? Tienes %d."
  L["Put in the flow"] = "Meter en el flujo"
  L["Count this item's purchases and sales in the flow from now on, those since recording began included."] =
    "Contar en el flujo las compras y ventas de este objeto a partir de ahora, incluidas las de desde que empezó " ..
    "el registro."
  L["Take out of the flow"] = "Sacar del flujo"
  L["For what isn't for selling: gear you wear, what you use. Its purchases and sales stop counting and its row " ..
    "goes; crafts still use it. Results: not in the flow lists it, to put it back in."] =
    "Para lo que no es para vender: equipo que llevas, lo que usas. Sus compras y ventas dejan de contar y su fila " ..
    "desaparece; las fabricaciones lo siguen usando. Resultados: fuera del flujo lo lista, para volver a meterlo."
  L["For stock that left without a sale: traded, mailed away, used, destroyed. It stops counting as stock, and " ..
    "its cost counts as lost. Asks how many first."] =
    "Para stock que salió sin venderse: comerciado, enviado por correo, usado, destruido. Deja de contar como " ..
    "stock, y su coste cuenta como perdido. Antes pregunta cuántos."
  L["Nothing of it is left to write off."] = "No queda nada de él que dar de baja."
  L["Undo the last write-off (%d)"] = "Deshacer la última baja (%d)"
  L["Taken out"] = "Sacado"
  L["Not used"] = "Sin uso"
  L["%d items you bought or sold that the flow leaves out, or that you took out. Right-click one to put it in."] =
    "%d objetos que compraste o vendiste y el flujo deja fuera, o que sacaste tú. Haz clic derecho en uno para " ..
    "meterlo."
  L["Right-click: take out of the flow"] = "Clic derecho: sacar del flujo"
  L["Right-click: put in the flow"] = "Clic derecho: meter en el flujo"
  L["In stock: %s at cost, worth %s today after the cut."] = "En stock: %s a su coste, valen %s hoy tras la comisión."
  L["%s: sold for %s, profit %s, net %s."] = "%s: vendido por %s, beneficio %s, neto %s."
  L["%s went on deposits lost, write-offs and crafts that make no item."] =
    "%s se fueron en depósitos perdidos, bajas y fabricaciones que no dan objeto."
  L["Recording since %s."] = "Registrando desde el %s."
  L["%s is in the flow now."] = "%s ya está en el flujo."
  L["%s is out of the flow. Results: not in the flow lists it, to put it back in."] =
    "%s está fuera del flujo. Resultados: fuera del flujo lo lista, para volver a meterlo."
  L["Write off..."] = "Dar de baja..."
  L["Write off"] = "Dar de baja"
  L["The last write-off of %s is undone: it counts as stock again."] =
    "Deshecha la última baja de %s: vuelve a contar como stock."
  L["Undo the last write-off"] = "Deshacer la última baja"
  L["Takes back the last write-off of this item, as if it had never been: what it took counts as stock again."] =
    "Anula la última baja de este objeto, como si nunca hubiera ocurrido: lo que se llevó vuelve a contar como stock."
  L["How many"] = "Cuántos"
  L["How many to write off, oldest first: at most what you have."] =
    "Cuántos dar de baja, los más antiguos primero: como mucho los que tienes."
  L["Cancel"] = "Cancelar"
  L["Wrote off %d %s: their cost counts as lost. Its details, under Results: everything, can undo it."] =
    "Dados de baja %d %s: su coste cuenta como perdido. Sus detalles, en Resultados: todo, pueden deshacerlo."
  L["They stop counting as stock, and what they cost counts as lost, taken from the period's net in the status " ..
    "bar. Undo the last write-off takes it back."] =
    "Dejan de contar como stock, y lo que costaron cuenta como perdido, restado del neto del periodo en la barra de " ..
    "estado. Deshacer la última baja lo anula."
  -- The jobs (Jobs.lua, and Flow's in the window)
  L["It makes nothing to sell."] = "No da nada que vender."
  L["One of its materials binds to who makes it, and another character needs it."] =
    "Uno de sus materiales se liga a quien lo fabrica, y lo necesita otro personaje."
  L["Learn: %s"] = "Aprender: %s"
  L["Craft: %s"] = "Fabricar: %s"
  L["Convert into: %s"] = "Convertir en: %s"
  L["Mail: %s"] = "Enviar: %s"
  L["Disenchant: %s"] = "Desencantar: %s"
  L["Sell: %s"] = "Vender: %s"
  L["Sell to a vendor: %s"] = "Vender a un vendedor: %s"
  L["done"] = "hecho"
  L["ready"] = "listo"
  L["waiting for the recipe"] = "espera la receta"
  L["waiting for the disenchants"] = "espera a desencantar"
  L["ready: %d"] = "listos: %d"
  L["not on %s yet"] = "aún no lo tiene %s"
  L["waiting for materials"] = "faltan materiales"
  L["not ready yet"] = "aún no"
  L["missing %d"] = "faltan %d"
  L["finished"] = "terminado"
  L["1 step left"] = "queda 1 paso"
  L["%d steps left"] = "quedan %d pasos"
  L["Buy: %s"] = "Comprar: %s"
  L["Finished"] = "Terminados"
  L["Task"] = "Tarea"
  L["Done"] = "Hechos"
  L["How many are done, of how many; of something to buy, how many you hold, of how many the crafts still to " ..
    "make take. ~: what disenchanting gives on average."] =
    "Cuántos llevas, de cuántos; de algo que comprar, cuántos tienes, de los que piden las fabricaciones que " ..
    "quedan. ~: lo que da de media desencantar."
  L["State"] = "Estado"
  L["For"] = "Para"
  L["To buy"] = "Por comprar"
  L["What the ones you still miss cost at today's lowest price."] =
    "Lo que cuestan los que aún te faltan al precio más bajo de hoy."
  L["Profit expected"] = "Beneficio previsto"
  L["Cost expected"] = "Coste previsto"
  L["From %s to %s."] = "De %s a %s."
  L["Steps"] = "Pasos"
  L["Added %s ago, at the prices of then."] = "Añadido hace %s, con los precios de entonces."
  L["%d of them"] = "%d de ellos"
  L["Missing"] = "Faltan"
  L["One costs now"] = "Cada uno cuesta hoy"
  L["What you have"] = "Lo que tienes"
  L["You hold"] = "Tienes"
  L["The jobs take"] = "Piden los encargos"
  L["Ready now"] = "Listos ya"
  L["You hold %s."] = "Tienes %s."
  L["What is left takes"] = "Lo que queda necesita"
  L["It counts by itself as you make them, on any of your characters."] =
    "Se cuenta solo según los haces, con cualquiera de tus personajes."
  L["list again: %d"] = "relistar: %d"
  L["to list: %d"] = "por poner: %d"
  L["open the mail: %d"] = "abre el correo: %d"
  L["sold: %d, mail in %s"] = "vendido: %d, correo en %s"
  L["sold: %d, mail on its way"] = "vendido: %d, correo en camino"
  L["Sold, mail on its way"] = "Vendido, correo en camino"
  L["What is up and what sold: by the auction house's Auctions tab, as you had it %s ago."] =
    "Lo que está puesto y lo vendido: según la pestaña Subastas de la casa de subastas, como la viste hace %s."
  L["Open the auction house's Auctions tab to know what sold before its mail arrives."] =
    "Abre la pestaña Subastas de la casa de subastas para saber qué se vendió antes de que llegue su correo."
  L["at %s"] = "a %s"
  L["What is left to do. Click one for which jobs it's for and what it takes; with the auction house open, " ..
    "something to buy or sell is searched there too, and a craft of yours opens in your profession window."] =
    "Lo que queda por hacer. Haz clic en una para ver para qué encargos es y lo que necesita; con la casa de " ..
    "subastas abierta, lo que hay que comprar o vender se busca allí también, y una fabricación tuya se abre en " ..
    "la ventana de tu profesión."
  L["Whether it can be done now with what you hold: ready: 5, five of them. Not on Khamul yet: another of your " ..
    "characters has what it takes. To list: what isn't on the auction house yet, and at what price, each; list " ..
    "again: some came back unsold. Sold, by the auction house's Auctions tab as you last had it: its mail is on its way."] =
    "Si se puede hacer ya con lo que tienes: listos: 5, cinco de ellos. Aún no lo tiene Khamul: lo que hace " ..
    "falta lo lleva otro de tus personajes. Por poner: lo que aún no está en la subasta, y a qué precio cada " ..
    "uno; relistar: volvió alguno sin venderse. Vendido, según la pestaña Subastas de la casa de subastas la última " ..
    "vez que la abriste: su correo está en camino."
  L["Expected"] = "Previsto"
  L["What the job should make once all of it sells, by the prices of when you added it."] =
    "Lo que debería ganar el encargo cuando se venda todo, con los precios de cuando lo añadiste."
  L["Made"] = "Ganado"
  L["What it has really made so far: what sold, after the cut, less what that cost you. A sale counts when " ..
    "you open its mail. ?: finished, and its sales weren't seen. ~: part of its cost is an estimate."] =
    "Lo que ha ganado de verdad hasta ahora: lo vendido, quitada la comisión, menos lo que te costó. Una venta " ..
    "cuenta cuando abres su correo. ?: terminado, y no se vieron sus ventas. ~: parte de su coste es una estimación."
  L["Made so far: %s."] = "Ganado hasta ahora: %s."
  L["Profit made"] = "Beneficio real"
  L["Profit so far"] = "Beneficio hasta ahora"
  L["It lost %s"] = "Perdió %s"
  L["It made %s"] = "Ganó %s"
  L["%s less than expected."] = "%s menos de lo previsto."
  L["%s more than expected."] = "%s más de lo previsto."
  L["They cost %s."] = "Costaron %s."
  L["What sold"] = "Lo vendido"
  L["To list"] = "Por poner"
  L["Listed now"] = "En subasta ahora"
  L["List each at"] = "Pon cada uno a"
  L["Price of each"] = "Precio de cada uno"
  L["You listed it at"] = "Lo pusiste a"
  L["The last time, %s ago."] = "La última vez, hace %s."
  L["The job counted on"] = "El encargo contaba con"
  L["When you added it."] = "Al añadirlo."
  L["An estimate: the job is from before this was kept."] = "Estimado: el encargo es de antes de guardarse esto."
  L["Each leaves %s."] = "Cada uno deja %s."
  L["The usual one: the lowest auction asks more."] = "El habitual: la subasta más baja pide más."
  L["By the lowest auction."] = "Según la subasta más baja."
  L["Seen today."] = "Vista hoy."
  L["Seen %d days ago: scan again."] = "Vista hace %d días: vuelve a escanear."
  L["Now"] = "Ahora"
  L["On another day"] = "Otro día"
  L["An estimate: the lowest auction was at that or more on %d of the last %d days scanned."] =
    "Estimado: la subasta más baja estuvo a eso o más %d de los últimos %d días escaneados."
  L["Today it is too."] = "Hoy también."
  L["Its median over %d days, by %s: %s."] = "Su mediana de %d días, según %s: %s."
  L["Sold over the region at"] = "En la región se vende a"
  L["What it really sold for on average, by %s."] = "Lo que se pagó de media, según %s."
  L["On none of the last %d days scanned did it reach what these cost."] =
    "Ninguno de los últimos %d días escaneados llegó a lo que te costaron."
  L["Better to a vendor"] = "Mejor a un vendedor"
  L["Not at today's price"] = "Al precio de hoy, no"
  L["Still pays"] = "Sigue compensando"
  L["Still pays, but less"] = "Compensa, pero menos"
  L["Each leaves %s at today's price."] = "Cada uno deja %s al precio de hoy."
  L["The job counted on %s."] = "El encargo contaba con %s."
  L["Not to lose, from"] = "Para no perder, desde"
  L["The lowest auction, %s, is under what these cost: wait, or list at %s or more."] =
    "La subasta más baja, %s, está por debajo de lo que costaron: espera, o ponlos a %s o más."
  L["A vendor pays more for one: %s."] = "Un vendedor paga más por uno: %s."
  L["Some came back unsold: list them again."] = "Alguno volvió sin venderse: ponlos otra vez."
  L["The auction of %d is over, sold or not: their mail says. Once you take it, the sold count and the rest are to " ..
    "list again."] = "La subasta de %d ha terminado, con venta o sin ella: lo dice su correo. Cuando lo recojas, los " ..
    "vendidos cuentan y el resto queda por poner otra vez."
  L["The price is 1c under the lowest auction (the same, when that is yours), or the usual one when that's " ..
    "lower, and never one that loses. Sales, listings and returns come from %s: a sale's money counts when you " ..
    "open its mail."] =
    "El precio es 1c menos que la subasta más baja (el mismo, si es tuya), o el habitual cuando es más bajo, y " ..
    "nunca uno con el que pierdas. Las ventas, lo puesto en subasta y las devoluciones vienen de %s: el dinero " ..
    "de una venta cuenta cuando abres su correo."
  L["Mark it as done once it's sold."] = "Márcalo como hecho cuando esté vendido."
  L["Mark it as done once it's sold. With %s loaded, sales count by themselves."] =
    "Márcalo como hecho cuando esté vendido. Con %s cargado, las ventas se cuentan solas."
  L["Jobs are what you set out to make. Add them from What to do (the whole plan, or one of its rows) or from " ..
    "any recipe's details: Add to jobs.\n\nBy task puts together what every job needs: one trip to the auction " ..
    "house, then one character's crafts after another's. By job shows each one with its own steps, to change how " ..
    "many it makes, finish it or delete it.\n\nCrafts and disenchants count by themselves, on any of your " ..
    "characters. Sales do too, with a ledger addon, when you open their mail; mails are marked by hand. What you " ..
    "hold is given to the oldest job first.\n\nShow has the Results too: what you hold and what each sale really " ..
    "made."] =
    "Los encargos son lo que te propones fabricar. Añádelos desde Qué hacer (el plan entero, o una de sus filas) " ..
    "o desde los detalles de cualquier receta: Añadir a encargos.\n\nPor tarea junta lo que necesitan todos los " ..
    "encargos: un solo viaje a la subasta, y luego las fabricaciones de un personaje tras otro. Por encargo " ..
    "muestra cada uno con sus pasos, para cambiar cuántos hace, terminarlo o borrarlo.\n\nLas fabricaciones y " ..
    "los desencantamientos se cuentan solos, con cualquiera de tus personajes. Las ventas también, con un addon " ..
    "de registro, al abrir su correo; los envíos se marcan a mano. Lo que tienes se reparte primero al encargo " ..
    "más antiguo.\n\nVer tiene también los Resultados: lo que tienes y lo que de verdad ganó cada venta."
  L["The finished ones made %s, of %s expected."] = "Los terminados ganaron %s, de %s previstos."
  L["To list: %d."] = "Por poner a la venta: %d."
  L["For what can't be seen from here: the mail, or something you did another way. By job, the same button takes " ..
    "it back."] =
    "Para lo que no se puede ver desde aquí: el correo, o algo que hiciste de otra forma. En Por encargo, el " ..
    "mismo botón lo deshace."
  L["Your open jobs have %d more to sell: they count too."] =
    "Tus encargos abiertos tienen %d más por vender: también cuentan."
  L["take it from the mail"] = "recógelo del correo"
  L["%d in the mail"] = "%d en el correo"
  L["Copy list"] = "Copiar lista"
  L["The same list as a line of text to paste into %s, which then counts what you buy."] =
    "La misma lista en una línea de texto para pegarla en %s, que luego cuenta lo que compras."
  L["Shopping list for %s"] = "Lista de compras para %s"
  L["Press Ctrl+C (Cmd+C on Mac) to copy it, then type %s and paste it there. It has only what is bought at the " ..
    "auction house. Each copy is a new list in %s: delete the old one."] =
    "Pulsa Ctrl+C (Cmd+C en Mac) para copiarla, luego escribe %s y pégala allí. Solo tiene lo que se compra en " ..
    "la subasta. Cada copia es una lista nueva en %s: borra la anterior."
  L["%d left out: your open jobs have them."] = "%d fuera: ya están en tus encargos abiertos."
  L["%s set aside for what those have to buy."] = "%s apartado para lo que les falta por comprar."
  L["%s: learn"] = "%s: aprender"
  L["%s: craft"] = "%s: fabricar"
  L["%s: convert"] = "%s: convertir"
  L["%s: disenchant"] = "%s: desencantar"
  L["Convert"] = "Convertir"
  L["Mail"] = "Enviar"
  L["finished by hand"] = "terminado a mano"
  L["Progress"] = "Progreso"
  L["Which of your characters does it."] = "Cuál de tus personajes lo hace."
  L["The job it's for, and how many more."] = "El encargo para el que es, y cuántos más."
  L["Bags and banks count, as Settings, Prices says, and so does what you bought or have in the mail."] =
    "Cuentan las bolsas y los bancos, como dice Ajustes, Precios, y también lo que compraste o tienes en el " ..
    "correo."
  L["jobs"] = "encargos"
  L["Period: %s"] = "Periodo: %s"
  L["Nothing here has \"%s\" in its name. Clear the search to see it all."] =
    "Nada de aquí tiene \"%s\" en su nombre. Borra la búsqueda para verlo todo."
  L["Click another row to see what else pays."] = "Haz clic en otra fila para ver qué más compensa."
  L["One list in %s with what every open job still needs from the auction house, less what you hold or have in " ..
    "the mail. It takes the place of the last one made here, never of a recipe's."] =
    "Una lista en %s con lo que aún necesitan de la subasta todos los encargos abiertos, menos lo que tienes o " ..
    "te espera en el correo. Ocupa el lugar de la última hecha aquí, nunca el de la de una receta."
  L["Open What to do"] = "Abrir Qué hacer"
  L["See your jobs"] = "Ver tus encargos"
  L["What pays now with your gold: add its plan, or any of its rows, to your jobs."] =
    "Lo que compensa ahora con tu oro: añade su plan, o cualquiera de sus filas, a tus encargos."
  L["In View: Flow, with what is left to do."] = "En Vista: Flujo, con lo que queda por hacer."
  L["Undo"] = "Deshacer"
  L["Mark as done in %d jobs"] = "Marcar como hecho en %d encargos"
  L["No open jobs. Add them from What to do or from a recipe's details."] =
    "No hay encargos abiertos. Añádelos desde Qué hacer o desde los detalles de una receta."
  L["%d finished."] = "%d terminados."
  L["%d open job, %s of profit expected."] = "%d encargo abierto, %s de beneficio previsto."
  L["%d open jobs, %s of profit expected."] = "%d encargos abiertos, %s de beneficio previsto."
  L["Nothing left to buy."] = "No queda nada por comprar."
  L["Left to buy: about %s."] = "Queda por comprar: unos %s."
  L["Some of it has no price."] = "Algo no tiene precio."
  L["%s list \"%s\" for every open job: %s"] = "Lista de %s \"%s\" para todos los encargos abiertos: %s"
  L["The open jobs need nothing from the auction house."] =
    "Los encargos abiertos no necesitan nada de la casa de subastas."
  L["By task"] = "Por tarea"
  L["What every job needs, together: all there is to buy, then each character's crafts, the mail, and what to " ..
    "sell."] =
    "Lo que necesitan todos los encargos, junto: todo lo que hay que comprar, y luego las fabricaciones de cada " ..
    "personaje, el correo y lo que hay que vender."
  L["By job"] = "Por encargo"
  L["Each job with its own steps. Click a job to change how many it makes, finish it or delete it."] =
    "Cada encargo con sus pasos. Haz clic en un encargo para cambiar cuántos hace, terminarlo o borrarlo."
  L["Add to jobs"] = "Añadir a encargos"
  L["%s is in your jobs."] = "%s está en tus encargos."
  L["View: Flow lists them, with what is left to do."] = "Vista: Flujo los lista, con lo que queda por hacer."
  L["It can't be a job."] = "No puede ser un encargo."
  L["Add the plan"] = "Añadir el plan"
  L["Adds every row of your plan to your jobs, but those an open job already has. They stay as they are now, " ..
    "whatever you spend."] =
    "Añade a tus encargos todas las filas de tu plan, menos las que ya tiene un encargo abierto. Se quedan como " ..
    "están ahora, gastes lo que gastes."
  L["%d job added."] = "%d encargo añadido."
  L["%d jobs added."] = "%d encargos añadidos."
  L["%d were there already."] = "%d ya estaban."
  L["Mark as done"] = "Marcar como hecho"
  L["%s: marked as done."] = "%s: marcado como hecho."
  L["%s: not done."] = "%s: sin hacer."
  L["How many the job makes. What is left, its cost and its profit follow in proportion."] =
    "Cuántos hace el encargo. Lo que queda, su coste y su beneficio cambian en proporción."
  L["Delete"] = "Borrar"
  L["Takes the job out of the list. What you made or bought for it stays yours. Asks once more."] =
    "Quita el encargo de la lista. Lo que fabricaste o compraste para él sigue siendo tuyo. Pregunta una vez más."
  L["Delete it?"] = "¿Borrarlo?"
  L["%s: deleted."] = "%s: borrado."
  L["Finish"] = "Terminar"
  L["Counts the job as finished as it is, its steps left undone too, or opens it again."] =
    "Da el encargo por terminado tal como está, aunque queden pasos, o lo abre de nuevo."
  L["%s: finished."] = "%s: terminado."
  L["%s: open again."] = "%s: abierto de nuevo."
  L["Open again"] = "Abrir de nuevo"
  L["Not done"] = "Sin hacer"
  L["Add again"] = "Añadir otra vez"
  L["Adds it to your jobs, in View: Flow: what is left to buy, craft, mail and sell, all your jobs together. It " ..
    "stays as it is now, whatever the prices do."] =
    "Lo añade a tus encargos, en Vista: Flujo: lo que queda por comprar, fabricar, enviar y vender, con todos " ..
    "tus encargos juntos. Se queda como está ahora, hagan lo que hagan los precios."
  L["An open job has it already."] = "Ya lo tiene un encargo abierto."
  L["%s x%d"] = "%s x%d"
  L["%s total"] = "%s total"
  L["Click to sort."] = "Clic para ordenar."
  L["Click to sort. Right-click to show it for the whole batch."] =
    "Clic para ordenar. Clic derecho para verlo para todo el lote."
  L["Click to sort. Right-click to show it per craft."] = "Clic para ordenar. Clic derecho para verlo por fabricación."
  L["Click to sort. Right-click to show it for each one."] = "Clic para ordenar. Clic derecho para verlo por unidad."
  L["Click to sort. Right-click to show it for all sold."] =
    "Clic para ordenar. Clic derecho para verlo para todos los vendidos."
  L["a material or the crafted item has no price"] = "un material o el objeto fabricado no tiene precio"
  L["one craft costs more than that"] = "una fabricación cuesta más que eso"
  L["it takes more than %s crafts"] = "hacen falta más de %s fabricaciones"
  L["the auctions seen get too dear before it gets there"] =
    "las subastas vistas se encarecen demasiado antes de llegar"
  L["it loses money"] = "pierde dinero"
  L["a batch that big doesn't sell fast, so Sell: Safe counts it at the vendor's price"] =
    "un lote tan grande no se vende rápido, así que Venta: segura lo cuenta al precio del vendedor"
  L["its materials cost the same at any size (only their lowest auction is known, or vendors sell them)"] =
    "sus materiales cuestan lo mismo con cualquier tamaño (solo se conoce su subasta más barata, o los venden " ..
    "vendedores)"
  L["your gold doesn't pay for one craft"] = "tu oro no paga una fabricación"
  L["your last scan listed the materials for %d craft"] =
    "tu último escaneo tenía en venta los materiales para %d fabricación"
  L["your last scan listed the materials for %d crafts"] =
    "tu último escaneo tenía en venta los materiales para %d fabricaciones"
  L["your last scan didn't list the materials for one craft"] =
    "tu último escaneo no tenía en venta los materiales para una fabricación"
  L["it can be made once every %s"] = "se puede hacer una vez cada %s"
  L["Can't make %d crafts: %s."] = "No se pueden hacer %d fabricaciones: %s."
  L["not one craft's worth sells in %s days"] = "ni lo de una fabricación se vende en %s días"
  L["one craft makes under %s%% on its cost"] = "una fabricación gana menos de un %s%% sobre su coste"
  L["its price is well over the usual, and near the usual one a craft makes under %s%%"] =
    "su precio está muy por encima del habitual, y cerca del habitual una fabricación gana menos de un %s%%"
  L["No best batch: %s."] = "Sin mejor lote: %s."
  L["No batch for %s: %s."] = "Sin lote por %s: %s."
  L["Doesn't make %s: %s."] = "No llega a ganar %s: %s."
  L["none"] = "nada"
  L["(DE)"] = "(des.)"
  L["All professions"] = "Todas las prof."
  L["Main professions"] = "Prof. principales"
  L["Filter"] = "Filtro"
  L["Which recipes to list. Known only: the ones this character knows. Known by my characters: your other " ..
    "characters' too (each one is added when you log in on it). Known + available: also the ones you can learn now, " ..
    "from a trainer or a pattern on sale. All recipes: every recipe in the game. Favorites: the ones you starred."] =
    "Qué recetas mostrar. Solo conocidas: las que conoce este personaje. De mis personajes: también las de tus " ..
    "otros personajes (cada uno se añade al entrar con él). Disponibles: también las que puedes aprender ya, de un " ..
    "instructor o de una receta en venta. Todas las recetas: todas las del juego. Favoritas: las que marcaste con " ..
    "la estrella."
  L["Profession"] = "Profesión"
  L["Sell (Crafts)"] = "Venta (Fabricaciones)"
  L["Where the crafted items are sold, for Sells for and Profit. AH: at the lowest auction, after the cut. Vendor: " ..
    "to a vendor. Highest: whichever pays more. Safe (with %s): the auction house only for items that sell " ..
    "fast, at no more than their usual price; else the vendor."] =
    "Dónde se venden los objetos fabricados, para Venta y Beneficio. Subasta: a la subasta más barata, tras la " ..
    "comisión. Vendedor: a un vendedor. Mejor: el que pague más. Segura (con %s): la casa de subastas solo " ..
    "para objetos que se venden rápido, como mucho a su precio habitual; si no, el vendedor."
  L["Sell (Disenchant)"] = "Venta (Desencantar)"
  L["What the materials each craft disenchants into count for. AH: their lowest auction, after the cut. Safe (with " ..
    "%s): the auction house only when they sell fast, at no more than their usual price; else the vendor."] =
    "Por cuánto cuentan los materiales que da cada fabricación al desencantarla. Subasta: su subasta más barata, " ..
    "tras la comisión. Segura (con %s): la casa de subastas solo cuando se venden rápido, como mucho a su " ..
    "precio habitual; si no, el vendedor."
  L["Craft materials"] = "Hacer materiales"
  L["Materials you can make. Cheapest: made when that costs less than buying, for the most profit. Best gold/h: " ..
    "made when that gives more gold per hour even at the lowest price it sells for, to craft faster; with Gold to " ..
    "earn or Best batch, as Cheapest, which reaches the gold in step. Fastest: always bought, the quickest. The " ..
    "same on all your characters."] =
    "Los materiales que puedes hacer. Más barato: se hacen cuando cuesta menos que comprarlos, para el mayor " ..
    "beneficio. Mejor oro/h: se hacen cuando eso da más oro por hora incluso al precio más bajo al que se venden, " ..
    "para fabricar más rápido; con Oro a ganar o Mejor lote, como Más barato, que llega al oro a la par. Más " ..
    "rápido: siempre se compran, lo más rápido. Igual en todos tus personajes."
  L["Batch"] = "Lote"
  L["How big each recipe's batch is: a number of crafts, as many as some gold buys, the fewest that earn some gold, " ..
    "or Best batch: where to stop buying, the first of: one more craft costing %d%% more than the one before (a " ..
    "price jump), the next craft making under %d%% of the first craft's margin or %d%% (all set in Settings, " ..
    "Prices), your gold, the listed materials, and on the auction house what sells in the Stock's steady days (with " ..
    "%s). A recipe's details say which, and where its materials get dearer."] =
    "Lo grande que es el lote de cada receta: un número de fabricaciones, tantas como compre cierto oro, las menos " ..
    "que ganen cierto oro, o Mejor lote: dónde dejar de comprar, lo primero de: una fabricación más que cueste un " ..
    "%d%% más que la anterior (un salto de precio), la siguiente fabricación ganando menos del %d%% del margen de " ..
    "la primera o un %d%% (todo se ajusta en Ajustes, Precios), tu oro, los materiales en venta, y en la casa de " ..
    "subastas lo que se vende en los días de buen ritmo de Stock (con %s). Los detalles de una receta dicen " ..
    "cuál, y dónde se encarecen sus materiales."
  L["Profitable only"] = "Solo rentables"
  L["Skill-ups only"] = "Solo suben habilidad"
  L["Confident only"] = "Solo fiables"
  L["trainer"] = "instructor"
  L["pattern"] = "receta"
  L["trainer?"] = "instructor?"
  L["drop"] = "botín"
  L["vendor"] = "vendedor"
  L["quest"] = "misión"
  L["world"] = "mundo"
  L["known"] = "conocida"
  L["learn"] = "aprender"
  L["No auction price addon is loaded: install %s, which TiboCraftProfit takes every price from."] =
    "No hay ningún addon de precios de subasta cargado: instala %s, del que TiboCraftProfit saca todos " ..
    "los precios."
  L["Open the auction house and run a scan with %s: TiboCraftProfit takes every price from it."] =
    "Abre la casa de subastas y haz un escaneo con %s: TiboCraftProfit saca de él todos los precios."
  L["%s has no price for any material yet: TiboCraftProfit takes every price from it."] =
    "%s aún no tiene precio para ningún material: TiboCraftProfit saca de él todos los precios."
  L["Open one of your profession windows, so TiboCraftProfit knows your recipes, or choose All recipes beside the " ..
    "search."] =
    "Abre una de tus ventanas de profesión, para que TiboCraftProfit conozca tus recetas, o elige Todas las recetas " ..
    "junto a la búsqueda."
  L["TiboCraftProfit reads professions only on an English client for now. All recipes (beside the search) still " ..
    "lists every recipe."] =
    "Por ahora TiboCraftProfit solo lee las profesiones en un cliente en inglés. Todas las recetas (junto a la " ..
    "búsqueda) sigue mostrando todas las recetas."
  L["Mining (Smelting)"] = "Minería (Fundición)"
  L["Open your %s window once, so TiboCraftProfit knows your recipes."] =
    "Abre una vez tu ventana de %s, para que TiboCraftProfit conozca tus recetas."
  L["To get started"] = "Para empezar"
  L["Each row is a recipe: what its materials cost, what it sells for and the profit left, at %s's prices."] =
    "Cada fila es una receta: lo que cuestan sus materiales, por cuánto se vende y el beneficio que queda, a los " ..
    "precios de %s."
  L["- Click a recipe for its materials, where to learn it and whether it's likely to sell. One you know also opens " ..
    "in your profession window."] =
    "- Haz clic en una receta para ver sus materiales, dónde aprenderla y si es probable que se venda. Una que " ..
    "conoces también se abre en tu ventana de profesión."
  L["- Point at a column's title, or at a dropdown, for what it means."] =
    "- Pasa el ratón por el título de una columna, o por un desplegable, para ver qué significa."
  L["- Click a column's title to sort by it."] = "- Haz clic en el título de una columna para ordenar por ella."
  L["- The star on a recipe's left adds it to your favorites."] =
    "- La estrella a la izquierda de una receta la añade a tus favoritas."
  L["Unfavorite"] = "Quitar fav."
  L["Favorite"] = "Favorita"
  L["Shopping list x%d"] = "Compras x%d"
  L["Shopping list"] = "Lista de compras"
  L["%s These details are for 1 craft."] = "%s Estos detalles son de 1 fabricación."
  L["Gear on the auction house worth more disenchanted than its price, from your last %s scan. Select an " ..
    "item for what it disenchants into; with the auction house open, clicking it also searches for it."] =
    "Equipo de la casa de subastas que vale más desencantado que su precio, según tu último escaneo de %s. " ..
    "Selecciona un objeto para ver lo que da al desencantarlo; con la casa de subastas abierta, hacer clic en él " ..
    "también lo busca."
  L["Stop (%d/%d)"] = "Parar (%d/%d)"
  L["Scan materials"] = "Buscar materiales"
  L[" Craft materials: cheapest, for %s (best gold/h in Settings, Prices)."] =
    " Hacer materiales: más barato, por %s (mejor oro/h en Ajustes, Precios)."
  L["seen by %s today"] = "vistos hoy por %s"
  L["Purchases and sales come from %s, which isn't loaded."] = "Las compras y ventas vienen de %s, que no está cargado."
  L["Reading what %s logged..."] = "Leyendo lo que registró %s..."
  L["Recording starts at your next login."] = "El registro empieza en tu próximo inicio de sesión."
  L[" (%d more hidden by the filters)"] = " (%d más ocultas por los filtros)"
  L["%d items worth more disenchanted than their auction price, %s%s.%s"] =
    "%d objetos que valen más desencantados que su precio en subasta, %s%s.%s"
  L[" (%d more need more Enchanting skill)"] = " (%d más necesitan más habilidad de Encantamiento)"
  L[" Gives: green, your %s Enchanting route still needs it."] =
    " Resultado: en verde, tu ruta de Encantamiento de %s aún lo necesita."
  L["No favorites yet: point at a recipe and click the star on its left."] =
    "Aún no hay favoritas: pasa el ratón por una receta y haz clic en la estrella de su izquierda."
  L["%d recipes, %d with a profitable batch: each at the size that makes the most, from the auctions seen of its " ..
    "materials%s. %s: none (select it for why).%s"] =
    "%d recetas, %d con un lote rentable: cada una al tamaño que más gana, según las subastas vistas de sus " ..
    "materiales%s. %s: ninguno (selecciónala para ver por qué).%s"
  L["%d recipes, %d with a batch for %s%s. %s: it takes more crafts; %s: it can't (select it for why).%s"] =
    "%d recetas, %d con un lote por %s%s. %s: hacen falta más fabricaciones; %s: no se puede (selecciónala para " ..
    "ver por qué).%s"
  L["%d recipes, %d with a batch making %s%s. %s: it takes more crafts; %s: it can't (select it for why).%s"] =
    "%d recetas, %d con un lote que gana %s%s. %s: hacen falta más fabricaciones; %s: no se puede (selecciónala " ..
    "para ver por qué).%s"
  L["%d recipes, %d fully priced%s%s.%s"] = "%d recetas, %d con todos sus precios%s%s.%s"
  L[", %d without the materials listed for %d crafts"] = ", %d sin los materiales en venta para %d fabricaciones"
  L[", %d with a cooldown (one craft at a time)"] = ", %d con tiempo de reutilización (una fabricación cada vez)"
  L["Other characters: %s (log in on one to add it). %s"] = "Otros personajes: %s (entra con uno para añadirlo). %s"
  L["No other characters yet (log in on one to add it). %s"] =
    "Aún no hay otros personajes (entra con uno para añadirlo). %s"
  L["The view's filters, batches and prices, the selling pace, which columns and details the window shows, the " ..
    "other addons, the minimap button, the look of every Tibo window. Also /tcp config."] =
    "Los filtros de la vista, lotes y precios, el ritmo de venta, qué columnas y detalles muestra la ventana, los " ..
    "otros addons, el botón del minimapa, el aspecto de todas las ventanas Tibo. También /tcp config."
  L["Filters"] = "Filtros"
  L["Filters: %s"] = "Filtros: %s"
  L["This list has no more filters."] = "Esta lista no tiene más filtros."
  L["The view's other filters, in a panel beside the window."] =
    "Los demás filtros de la vista, en un panel junto a la ventana."
  L["Changed, so they decide what's listed: %s."] = "Cambiados, así que deciden qué se muestra: %s."
  L["Search"] = "Buscar"
  L["Remove from favorites"] = "Quitar de favoritas"
  L["Add to favorites"] = "Añadir a favoritas"
  L["Couldn't create the shopping list: %s"] =
    "No se pudo crear la lista de compras: %s"
  L["Create a shopping list in %s with the materials for this recipe's batch. Materials you can make are " ..
    "replaced by what they're made from when making that many costs less than buying them. It also searches the " ..
    "crafted item and, in Disenchant (crafted), what it disenchants into, to refresh their prices."] =
    "Crea una lista de compras en %s con los materiales para el lote de esta receta. Los materiales que " ..
    "puedes hacer se cambian por aquello de lo que se hacen cuando hacer tantos cuesta menos que comprarlos. También " ..
    "busca el objeto fabricado y, en Desencantar (fabricado), lo que da al desencantarlo, para actualizar sus " ..
    "precios."
  L["Crafts: the same number of crafts for every recipe. Gold to spend: as many crafts of each recipe as its " ..
    "materials fit in this much gold. Gold to earn: the fewest crafts of each recipe that make this much profit. " ..
    "Materials cost what buying that many would. Profit, Cost, Sells for and Disenchant are for the whole batch or " ..
    "per craft, as their titles say (right-click a title to switch), Time is how long the batch takes and Gold/h " ..
    "its profit per hour; the shopping list buys for it."] =
    "Fabricaciones: el mismo número de fabricaciones para cada receta. Oro a gastar: tantas fabricaciones de cada " ..
    "receta como materiales quepan en este oro. Oro a ganar: las menos fabricaciones de cada receta que den este " ..
    "beneficio. Los materiales cuestan lo que costaría comprar tantos. Beneficio, Coste, Venta y Desencantar son " ..
    "para todo el lote o por fabricación, como dicen sus títulos (clic derecho en un título para cambiarlo), Tiempo " ..
    "es lo que tarda el lote y Oro/h su beneficio por hora; la lista de compras compra para él."
  L["With the auction house open, search every auction material of the recipes in the list (and of the materials " ..
    "you can make) for all its auctions, so batches are priced from them. Faster than a full scan; searching in " ..
    "%s meanwhile skips a material."] =
    "Con la casa de subastas abierta, busca todas las subastas de cada material de subasta de las recetas de la " ..
    "lista (y de los materiales que puedes hacer), para valorar los lotes con ellas. Más rápido que un escaneo " ..
    "completo; buscar en %s mientras tanto se salta un material."
  L["Only recipes that make a profit, with a batch the auctions in your last scan have the materials for."] =
    "Solo recetas que dan beneficio, con un lote para el que tienen materiales las subastas de tu último escaneo."
  L["Only recipes that can still give a skill point (orange, yellow or green) to whoever crafts them: you, or with " ..
    "Known by my characters, the character in Skill. With Profitable only, the ones that pay to level."] =
    "Solo recetas que aún pueden dar un punto de habilidad (naranja, amarillo o verde) a quien las fabrique: tú o, " ..
    "con De mis personajes, el personaje de Habilidad. Con Solo rentables, las que salen a cuenta para subir."
  L["Only recipes with a Confidence (Conf) of %d or more: likely enough to sell that the profit is worth the risk " ..
    "of it not selling."] =
    "Solo recetas con una Confianza (Conf) de %d o más: con bastantes probabilidades de venderse como para que el " ..
    "beneficio valga el riesgo de que no se vendan."
  L["One result only"] = "Solo un resultado"
  L["Only crafts that disenchant into the same material every time, or all but 1 in 100: mostly blue and epic gear. " ..
    "Green gear gives dust, an essence or a shard by chance, so its value is an average."] =
    "Solo fabricaciones que al desencantarse dan siempre el mismo material, o todas menos 1 de cada 100: sobre todo " ..
    "equipo azul y épico. El equipo verde da polvo, una esencia o un fragmento al azar, así que su valor es una media."
  L["Reset"] = "Limpiar"
  L["Set the view's filters back to how they start, the ones in Filters too. Sell, Batch and the search stay."] =
    "Devuelve los filtros de la vista a como empiezan, también los de Filtros. Venta, Lote y la búsqueda se quedan."
  L["TiboCraftProfit: share your recordings"] = "TiboCraftProfit: comparte tus registros"
  L["Press Ctrl+C (Cmd+C on Mac) to copy, then post it as a comment on TiboCraftProfit's CurseForge page. It " ..
    "contains only trainer skill levels, merchant items and disenchant results you've seen."] =
    "Pulsa Ctrl+C (Cmd+C en Mac) para copiarlo y publícalo como comentario en la página de TiboCraftProfit en " ..
    "CurseForge. Solo contiene niveles de habilidad de instructor, objetos de mercader y resultados de desencantamiento que has visto."
  L["Create All:  |cffffffff%d|r craft  ·  |cffffffff~%s|r"] =
    "Crear todo:  |cffffffff%d|r fabricación  ·  |cffffffff~%s|r"
  L["Create All:  |cffffffff%d|r crafts  ·  |cffffffff~%s|r"] =
    "Crear todo:  |cffffffff%d|r fabricaciones  ·  |cffffffff~%s|r"

  -- Tour.lua
  L["Welcome to TiboCraftProfit"] = "Te damos la bienvenida a TiboCraftProfit"
  L["Your professions' recipes, priced at today's auctions: what pays most is on top. Click one to see whether to " ..
    "make it."] =
    "Las recetas de tus profesiones, a precios de subasta de hoy: lo que más deja está arriba. Haz clic en una " ..
      "para ver si te compensa."
  L["click a recipe."] = "haz clic en una receta."
  L["Is it worth making?"] = "¿Compensa hacerla?"
  L["The answer first: Craft it, With care or Don't craft it, and why. Then what you make, what you'd get if it " ..
    "doesn't sell, the price to list it at and where to get each material."] =
    "Primero la respuesta: Fabrícala, Con cuidado o No la fabriques, y por qué. Luego lo que ganas, lo que " ..
      "sacarías si no se vende, a qué precio ponerla y de dónde sale cada material."
  L["What the columns say"] = "Qué dicen las columnas"
  L["Profit already has the auction house's cut off. Stock: how many days it would take to sell. Conf, 0 to 10: " ..
    "how far to trust the profit. Click a title to sort by it, or point at it for what it means."] =
    "El beneficio ya descuenta la comisión de la subasta. Stock: cuántos días tardaría en venderse. Conf, de 0 a " ..
      "10: cuánto fiarte del beneficio. Haz clic en un título para ordenar, o pasa el ratón para ver qué " ..
      "significa."
  L["How many to make"] = "Cuántas hacer"
  L["A number of crafts, the gold you want to spend or to earn, or Best batch: it stops where the next one's " ..
    "materials get too dear, or where you'd have more than sells."] =
    "Un número, el oro que quieres gastar o ganar, o Mejor lote: para cuando los materiales de la siguiente salen " ..
      "demasiado caros, o cuando tendrías más de lo que se vende."
  L["Where you sell"] = "Dónde vendes"
  L["At the auction house, to a vendor, or to whichever pays more. Safe counts on the auction house only for what " ..
    "sells fast, at no more than its usual price."] =
    "En la subasta, al vendedor o donde paguen más. Segura solo cuenta con la subasta para lo que se vende " ..
      "rápido, y nunca por encima de su precio habitual."
  L["Buy the materials"] = "Comprar los materiales"
  L["Makes an Auctionator list with what the batch needs, less what you already have. Search it at the auction " ..
    "house and buy."] =
    "Hace una lista de Auctionator con lo que necesita el lote, menos lo que ya tienes. Búscala en la casa de " ..
      "subastas y compra."
  L["Prices you can trust"] = "Precios de los que fiarte"
  L["With the auction house open, this reads every auction of the materials, so a batch costs what all of it " ..
    "costs, not what the cheapest one does."] =
    "Con la casa de subastas abierta, lee todas las subastas de los materiales: así el lote cuesta lo que cuesta " ..
      "entero, no lo que cuesta el más barato."
  L["More ways to make gold"] = "Más formas de ganar oro"
  L["Crafts is only one of the views. The next cards open the others one by one."] =
    "Fabricaciones es solo una de las vistas. Las próximas tarjetas abren las demás, una a una."
  L["pick another view here."] = "elige aquí otra vista."
  L["If you only look at one view, this one. Your plan is on top: what to do now with the gold you have, from " ..
    "crafts, gear to disenchant, things to resell and what's in your bags."] =
    "Si solo miras una vista, que sea esta. Arriba está tu plan: qué hacer ahora con el oro que tienes, entre " ..
      "fabricaciones, equipo para desencantar, cosas que revender y lo que llevas en las bolsas."
  L["Step by step"] = "Paso a paso"
  L["Each row of the plan has its steps in order: what to buy, make, mail, disenchant and sell, and with which of " ..
    "your characters."] =
    "Cada fila del plan tiene sus pasos en orden: qué comprar, fabricar, enviar, desencantar y vender, y con cuál " ..
      "de tus personajes."
  L["How much to risk"] = "Cuánto arriesgar"
  L["Safest counts on low prices and small batches; Most profit, on high ones and big batches. At its sides: " ..
    "whether your other characters help, and the most to spend."] =
    "Más segura cuenta con precios bajos y lotes pequeños; Más beneficio, con precios altos y lotes grandes. A " ..
      "los lados: si ayudan tus otros personajes y cuánto gastar como máximo."
  L["Transmutes, Mooncloth and the like, by what they make a day. In gold, the ones to make: of those that share " ..
    "a cooldown, only the best."] =
    "Transmutaciones, tela lunar y similares, por lo que dejan al día. En dorado, las que hacer: de las que " ..
      "comparten tiempo de reutilización, solo la mejor."
  L["The same crafts, but disenchanted, their dust and essences sold: at times it makes more than the item. The " ..
    "details say which of your characters can."] =
    "Las mismas fabricaciones, pero desencantadas y vendiendo su polvo y sus esencias: a veces deja más que el " ..
      "objeto. Los detalles dicen cuál de tus personajes puede."
  L["Gear on sale for less than its materials are worth. Click one with the auction house open to search for it."] =
    "Equipo a la venta por menos de lo que valen sus materiales. Haz clic en uno con la casa de subastas abierta " ..
      "para buscarlo."
  L["Recipes a vendor sells for less than the auction house asks: who has them, where, and what you make on each. " ..
    "Show on the map takes you to the vendor."] =
    "Recetas que un vendedor da por menos de lo que piden en la subasta: quién las tiene, dónde y lo que ganas " ..
      "con cada una. Ver en el mapa te lleva al vendedor."
  L["Your jobs"] = "Tus encargos"
  L["Add to jobs, in a recipe's details, brings it here with all that's left to do: buy, craft, mail and sell. " ..
    "What you craft and disenchant is ticked off by itself."] =
    "Añadir a encargos, en los detalles de una receta, la trae aquí con todo lo que falta: comprar, fabricar, " ..
      "enviar y vender. Lo que fabricas y desencantas se tacha solo."
  L["What you really made"] = "Lo que ganaste de verdad"
  L["Also in Flow: for each item, what it cost you, what it sold for and the lowest price that gets your gold " ..
    "back. It needs Journalator, which notes what you buy and sell."] =
    "En Flujo: de cada objeto, lo que te costó, por cuánto se vendió y el precio mínimo para recuperar tu oro. " ..
      "Necesita Journalator, que anota lo que compras y vendes."
  L["Which columns to show, which addons give the prices and what counts as already yours. The tour is in " ..
    "General, Look, to see it again."] =
    "Qué columnas se ven, qué addons dan los precios y qué cuenta como que ya tienes. La visita se repite en " ..
      "General, Aspecto."
end
