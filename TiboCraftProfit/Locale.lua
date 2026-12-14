local addonName, ns = ...

-- The texts players read: English as written in the code, where the English sentence is its own key, and Spanish
-- for esES and esMX (one table for both); L[key] is the key itself when there is no Spanish. What varies goes in %s
-- and %d, in the same order in both languages. Not translated: slash commands, saved values, /tcp debug and the
-- export string. Profession names stay English in the data and wherever they are compared: ns.ProfessionText
-- (Core.lua) shows them. The "what's new" notes keep their Spanish in Changelog.lua.
-- The client's own Spanish words (professions, Auctionator's options) are from the installed addons' Spanish
-- locales, not seen in game.
-- License: GPL-3.0-or-later.
local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

local locale = GetLocale and GetLocale()
ns.Spanish = locale == "esES" or locale == "esMX"
-- A day as the player's language writes it (date's format): "Dec 08", "08/12". The game's month names are English.
ns.DAY_FORMAT = ns.Spanish and "%d/%m" or "%b %d"

if ns.Spanish then
  -- Core.lua (ns.Adapters.Pace)
  L["Prices from AHledger (ahledger.com)"] = "Precios de AHledger (ahledger.com)"

  -- Changelog.lua
  L["|cffffd100Version %s|r"] = "|cffffd100Versión %s|r"
  L["TiboCraftProfit: what's new"] = "TiboCraftProfit: novedades"
  L["Got it"] = "Entendido"
  L["TiboCraftProfit: type /tcp or click the coin on the minimap. The window says how to start."] =
    "TiboCraftProfit: escribe /tcp o haz clic en la moneda del minimapa. La ventana te dice cómo empezar."

  -- Core.lua
  L["Alchemy"] = "Alquimia"
  L["Blacksmithing"] = "Herrería"
  L["Cooking"] = "Cocina"
  L["Enchanting"] = "Encantamiento"
  L["Engineering"] = "Ingeniería"
  L["First Aid"] = "Primeros auxilios"
  L["Fishing"] = "Pesca"
  L["Leatherworking"] = "Peletería"
  L["Mining"] = "Minería"
  L["Tailoring"] = "Sastrería"
  L["Stock, usual price, Sell: Safe, how fast the suggested price sells"] =
    "Stock, precio habitual, Venta: segura, lo rápido que se vende el precio sugerido"
  L["Your last sale and return, what you paid for materials, the suggested price's cap, and the Flow tab's " ..
    "purchases and sales"] =
    "Tu última venta y devolución, lo que pagaste por los materiales, el tope del precio sugerido y las compras y " ..
    "ventas de la pestaña Flujo"
  L["Trainer levels and fees TiboCraftProfit hasn't recorded, where classic patterns come from, and /tcp path"] =
    "Niveles y precios de instructor que TiboCraftProfit no ha registrado, de dónde salen las recetas clásicas, y " ..
    "/tcp path"
  L["The Upgrades tab"] = "La pestaña Mejoras"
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
  L["|cffffd100TiboCraftProfit:|r couldn't read the auction house results: %s"] =
    "|cffffd100TiboCraftProfit:|r no se pudieron leer los resultados de la casa de subastas: %s"
  L["|cffff4040Only %d %s listed in your last scan; this needs %d.|r"] =
    "|cffff4040Solo %d %s en venta en tu último escaneo; esto necesita %d.|r"
  L["|cffffd100TiboCraftProfit:|r %s list \"%s\" for %d craft: %s"] =
    "|cffffd100TiboCraftProfit:|r lista de %s \"%s\" para %d fabricación: %s"
  L["|cffffd100TiboCraftProfit:|r %s list \"%s\" for %d crafts: %s"] =
    "|cffffd100TiboCraftProfit:|r lista de %s \"%s\" para %d fabricaciones: %s"
  L["|cffffd100TiboCraftProfit:|r %s needs nothing from the auction house."] =
    "|cffffd100TiboCraftProfit:|r %s no necesita nada de la casa de subastas."
  L["|cffffd100TiboCraftProfit:|r The list also searches %s and what it disenchants into (%s), to refresh their " ..
    "prices."] =
    "|cffffd100TiboCraftProfit:|r La lista también busca %s y lo que da al desencantarlo (%s), para actualizar sus " ..
    "precios."
  L["|cffffd100TiboCraftProfit:|r The list also searches %s, to refresh its price."] =
    "|cffffd100TiboCraftProfit:|r La lista también busca %s, para actualizar su precio."
  L["|cffffd100TiboCraftProfit:|r From vendors: %s"] = "|cffffd100TiboCraftProfit:|r De vendedores: %s"
  L["|cffffd100TiboCraftProfit:|r You already have: %s"] = "|cffffd100TiboCraftProfit:|r Ya tienes: %s"
  L["Enchanting skill to disenchant: %s"] = "Habilidad de Encantamiento para desencantarlo: %s"
  L["unknown"] = "desconocida"
  L["Auction price: %s"] = "Precio en subasta: %s"
  L["Disenchants into:"] = "Al desencantarlo da:"
  L["  %s%% %sx %s: %s each"] = "  %s%% %sx %s: %s c/u"
  L["Disenchant value (after cut): %s"] = "Valor al desencantar (tras la comisión): %s"
  L["Profit: %s"] = "Beneficio: %s"
  L["Click the item with the auction house open to search for it."] =
    "Haz clic en el objeto con la casa de subastas abierta para buscarlo."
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
  L["Slot: %s"] = "Ranura: %s"
  L["Gain for %s: +%.1f%s"] = "Ganancia para %s: +%.1f%s"
  L[" (fills an empty slot)"] = " (ocupa una ranura vacía)"
  L["Buy it on the auction house: %s"] = "Cómpralo en la casa de subastas: %s"
  L["Crafted by %s (%s %d), with %s"] = "Lo fabrica %s (%s %d), con %s"
  L["Crafted by %s (%s %d) once they learn it, with %s"] = "Lo fabrica %s (%s %d) cuando la aprenda, con %s"
  L["Craft cost: %s"] = "Coste de fabricación: %s"
  L["On the auction house today: %s"] = "En la casa de subastas hoy: %s"
  L["no"] = "no"
  L["It can still give %s a skill point (%s)."] = "Aún puede dar a %s un punto de habilidad (%s)."
  L["Crafting it saves %s over buying it."] = "Fabricarlo ahorra %s frente a comprarlo."
  L["Buying it costs %s less than crafting it."] = "Comprarlo cuesta %s menos que fabricarlo."
  L["It binds when picked up, so %s has to craft it."] = "Se liga al recogerlo, así que %s tiene que fabricarlo."
  L["Gain per gold: %.2f"] = "Ganancia por oro: %.2f"
  L["Lighter armor than %s's class wears."] = "Armadura más ligera que la que lleva la clase de %s."
  L["Its gain and price are for this random suffix; the item's other suffixes on the auction house have rows of " ..
    "their own."] =
    "Su ganancia y su precio son de este sufijo aleatorio; los otros sufijos del objeto en la casa de subastas " ..
    "tienen sus propias filas."
  L["It comes with random suffixes (\"of the Bear\"). The gain is without one, so the suffix adds to it; the price " ..
    "is for any suffix, so check which one you buy."] =
    "Viene con sufijos aleatorios (\"del oso\"). La ganancia es sin sufijo, así que el sufijo la aumenta; el precio " ..
    "es de cualquier sufijo, así que mira cuál compras."
  L["It comes with random suffixes (\"of the Bear\"). The gain is without one, so the suffix adds to it."] =
    "Viene con sufijos aleatorios (\"del oso\"). La ganancia es sin sufijo, así que el sufijo la aumenta."
  L["The gain is Forever Leveling BiS's score for %s's main spec over what they wore%s."] =
    "La ganancia es la puntuación de Forever Leveling BiS para la especialización principal de %s sobre lo que " ..
    "llevaba%s."
  L[" on %d %b at %H:%M"] = " el %d/%m a las %H:%M"
  L["Click it with the auction house open to search for it."] =
    "Haz clic con la casa de subastas abierta para buscarlo."
  L["Click it to open the recipe."] = "Haz clic para abrir la receta."
  L["nothing buys it"] = "nadie lo compra"
  L["no profit at these prices"] = "sin beneficio a estos precios"
  L["a vendor buys it"] = "lo compra un vendedor"
  L["no sales data"] = "sin datos de ventas"
  L["a guess, sales data needs AHledger"] = "una estimación, los datos de ventas necesitan AHledger"
  L["price from %s"] = "precio de %s"
  L["yesterday"] = "ayer"
  L["%s days ago"] = "hace %s días"
  L["price %d%% over the usual"] = "precio un %d%% por encima del habitual"
  L["price falling (7 days %d%% under 30)"] = "precio bajando (7 días un %d%% por debajo de 30)"
  L["your last one came back"] = "el último que pusiste volvió"
  L["learning it costs %s (%d crafts to pay back)"] = "aprenderla cuesta %s (%d fabricaciones para recuperarlo)"
  L["never seen on the auction house by Auctionator"] = "Auctionator nunca lo ha visto en la casa de subastas"
  L["seen today"] = "visto hoy"
  L["seen yesterday"] = "visto ayer"
  L["seen %d days ago"] = "visto hace %d días"
  L["in the last full scan, %s ago"] = "en el último escaneo completo, hace %s"
  L["not in the last full scan, %s ago"] = "no estaba en el último escaneo completo, hace %s"
  L["auction %s"] = "subasta %s"
  L["Confidence"] = "Confianza"
  L["Cost per craft, now and at what you paid"] = "Coste por fabricación, ahora y a lo que pagaste"
  L["Profit"] = "Beneficio"
  L["Gold per hour"] = "Oro por hora"
  L["What it sells for"] = "Por cuánto se vende"
  L["If it doesn't sell"] = "Si no se vende"
  L["Will it sell?"] = "¿Se venderá?"
  L["Suggested price"] = "Precio sugerido"
  L["Stock: how fast it sells"] = "Stock: lo rápido que se vende"
  L["How long to post for"] = "Cuánto tiempo publicarlo"
  L["Your last sale and return"] = "Tu última venta y devolución"
  L["Materials"] = "Materiales"
  L["What made materials take"] = "Lo que llevan los materiales fabricados"
  L["What you paid"] = "Lo que pagaste"
  L["Notes: auctions seen, what you hold"] = "Notas: subastas vistas, lo que tienes"
  L["Batch sizes: where materials get dearer, the best size"] =
    "Tamaños de lote: dónde se encarecen los materiales, el mejor tamaño"
  L["Disenchant"] = "Desencantar"
  L["Learn"] = "Aprender"
  L["%s paid"] = "%s sobre lo pagado"
  L["Known by %s. Skill points: yellow from %s, grey from %s%s"] =
    "La conoce %s. Puntos de habilidad: amarillo desde %s, gris desde %s%s"
  L[" (|c%s%s|r at their %d)"] = " (|c%s%s|r con su %d)"
  L["Known. Skill points: yellow from %s, grey from %s%s"] =
    "Conocida. Puntos de habilidad: amarillo desde %s, gris desde %s%s"
  L["Skill points: yellow from %s, grey from %s%s"] = "Puntos de habilidad: amarillo desde %s, gris desde %s%s"
  L[" (|c%s%s|r at your %d)"] = " (|c%s%s|r con tu %d)"
  L["|cffff4040Data issue: %s|r"] = "|cffff4040Problema en los datos: %s|r"
  L["Profit, %d craft"] = "Beneficio, %d fabricación"
  L["Profit, %d crafts"] = "Beneficio, %d fabricaciones"
  L["|cffff4040Profit unknown|r: %s"] = "|cffff4040Beneficio desconocido|r: %s"
  L["a material has no price"] = "un material no tiene precio"
  L["a material it disenchants into has no price"] = "un material que da al desencantarlo no tiene precio"
  L["vendors don't buy it"] = "los vendedores no lo compran"
  L["the crafted item has no price, Auctionator has seen none on sale"] =
    "el objeto fabricado no tiene precio, Auctionator no ha visto ninguno en venta"
  L["|cffa0a0a0Gold per hour unknown: the game gave no cast time|r"] =
    "|cffa0a0a0Oro por hora desconocido: el juego no dio el tiempo de lanzamiento|r"
  L["|cffff4040Sells for nothing|r: vendors don't buy it"] =
    "|cffff4040No se vende por nada|r: los vendedores no lo compran"
  L[": %s each"] = ": %s c/u"
  L["Disenchanted, its materials %s%s"] = "Desencantado, sus materiales %s%s"
  L["as Sell: Safe counts them, under Disenchant"] = "como los cuenta Venta: segura, en Desencantar"
  L["sold on the auction house after the cut"] = "vendidos en la casa de subastas tras la comisión"
  L["Gold per hour counts the time to disenchant them too"] =
    "El oro por hora cuenta también el tiempo de desencantarlos"
  L["To vendors%s"] = "A vendedores%s"
  L["On the auction house, after the cut%s"] = "En la casa de subastas, tras la comisión%s"
  L["Master Chef %d: %.1f made per craft on average (set in Settings, Prices)"] =
    "Master Chef %d: %.1f por fabricación de media (en Ajustes, Precios)"
  L["|cffff4040Price from %s|r: none listed in Auctionator's scans since, so search for it before crafting"] =
    "|cffff4040Precio de %s|r: ninguno en venta en los escaneos de Auctionator desde entonces, así que búscalo " ..
    "antes de fabricar"
  L["|cffff4040Vendors pay more than the auction house: vendor it instead|r"] =
    "|cffff4040Los vendedores pagan más que la casa de subastas: mejor véndelo a un vendedor|r"
  L["Vendors pay %s each"] = "Los vendedores pagan %s c/u"
  L["Vendors pay nothing"] = "Los vendedores no pagan nada"
  L["On the auction house: %s each after the cut%s"] = "En la casa de subastas: %s c/u tras la comisión%s"
  L["  |cff40c040(more than vendors pay)|r"] = "  |cff40c040(más de lo que pagan los vendedores)|r"
  L["|cffa0a0a0Sell: Safe counts no auction sale: %s|r"] =
    "|cffa0a0a0Venta: segura no cuenta ninguna venta en subasta: %s|r"
  L["it has no auction price"] = "no tiene precio en subasta"
  L["AHledger has no sales for it"] = "AHledger no tiene ventas suyas"
  L["it doesn't sell fast"] = "no se vende rápido"
  L["the vendor pays more"] = "el vendedor paga más"
  L["If it doesn't sell: %s%s"] = "Si no se vende: %s%s"
  L["Materials at what you paid: %s%s  |cffa0a0a0(%s)|r"] = "Materiales a lo que pagaste: %s%s  |cffa0a0a0(%s)|r"
  L["vendor it for %s"] = "véndelo a un vendedor por %s"
  L["it can't be vendored"] = "no se puede vender a un vendedor"
  L[", lose the %s deposit (%d h)"] = ", pierdes el depósito de %s (%d h)"
  L[", less the deposit (%d h)"] = ", menos el depósito (%d h)"
  L["|cff%sConfidence: %d/10|r  |cffa0a0a0%s%s|r"] = "|cff%sConfianza: %d/10|r  |cffa0a0a0%s%s|r"
  L["about %d%% chance it sells, %s: "] = "un %d%% de probabilidad de venderse, %s: "
  L["and no loss if it doesn't"] = "y sin pérdida si no"
  L["worth the risk above %d%%"] = "vale el riesgo por encima del %d%%"
  L["Cost per craft: %s"] = "Coste por fabricación: %s"
  L["Cost per craft: %s now; %s at what you paid%s  |cffa0a0a0(%s)|r"] =
    "Coste por fabricación: %s ahora; %s a lo que pagaste%s  |cffa0a0a0(%s)|r"
  L["%d%% less"] = "un %d%% menos"
  L["%d%% more"] = "un %d%% más"
  L["|cffff4040Suggested: vendor it.|r Listed at %s each, you'd get less than vendors pay"] =
    "|cffff4040Sugerido: véndelo a un vendedor.|r Publicado a %s c/u, sacarías menos de lo que pagan los vendedores"
  L["|cffa0a0a0Sell counts no auction sale. To list it anyway:|r"] =
    "|cffa0a0a0Venta no cuenta ninguna venta en subasta. Para publicarlo de todos modos:|r"
  L["Suggested price: list at |cff40c040%s|r each, you get %s after the cut"] =
    "Precio sugerido: publícalo a |cff40c040%s|r c/u, recibes %s tras la comisión"
  L["1c under the cheapest auction, %s"] = "1c por debajo de la subasta más barata, %s"
  L["1c under your last return"] = "1c por debajo de tu última devolución"
  L["capped at %s"] = "limitado a %s"
  L["; Sell: Safe counts it"] = "; Venta: segura lo cuenta"
  L["Stock: %s%s|r with your %d, %s%s (%d listed, ~%s sold a day)"] =
    "Stock: %s%s|r con tus %d, %s%s (%d en venta, ~%s vendidos al día)"
  L["never sells"] = "nunca se vende"
  L["%.1f days"] = "%.1f días"
  L[" at its usual price"] = " a su precio habitual"
  L["Post for 24 h: no deposit to lose, vendors don't buy it"] =
    "Publícalo por 24 h: no hay depósito que perder, los vendedores no lo compran"
  L["Post for %d h now, until tomorrow %02d:%02d, to run through the evening (%02d:00-%02d:00 realm time): deposit " ..
    "%s"] =
    "Publícalo por %d h ahora, hasta mañana a las %02d:%02d, para cubrir la noche (%02d:00-%02d:00 hora del reino): " ..
    "depósito %s"
  L["Post for %d h now, until %02d:%02d, to run through the evening (%02d:00-%02d:00 realm time): deposit %s"] =
    "Publícalo por %d h ahora, hasta las %02d:%02d, para cubrir la noche (%02d:00-%02d:00 hora del reino): depósito %s"
  L["  |cffa0a0a0or wait until %02d:00 and post for 2 h: deposit %s|r"] =
    "  |cffa0a0a0o espera a las %02d:00 y publícalo por 2 h: depósito %s|r"
  L["|cffffd100No duration is likely to sell all of it:|r post fewer, or vendor it (24 h deposit: %s)"] =
    "|cffffd100Ninguna duración parece vender todo:|r publica menos, o véndelo a un vendedor (depósito de 24 h: %s)"
  L["Usual price: %s (median over %d days)%s"] = "Precio habitual: %s (mediana de %d días)%s"
  L[", 30 days %s to %s"] = ", 30 días de %s a %s"
  L["|cffff4040Auctionator's price %s is %d%% above it: it may not sell at that.|r"] =
    "|cffff4040El precio de Auctionator, %s, está un %d%% por encima: puede que no se venda a ese precio.|r"
  L["Your last sale: %s each, %s ago"] = "Tu última venta: %s c/u, hace %s"
  L["Your last return: %s, %s %s ago"] = "Tu última devolución: %s, %s hace %s"
  L["%s each"] = "%s c/u"
  L["price unknown"] = "precio desconocido"
  L["returned"] = "devuelta"
  L["Materials, per craft%s%s"] = "Materiales, por fabricación%s%s"
  L["|cffa0a0a0%syou paid %s on average (%d, the latest %s %s ago)|r"] =
    "|cffa0a0a0%spagaste %s de media (%d, el último a %s hace %s)|r"
  L["|cffa0a0a0%sfrom %gx %s: %s%s%s%s|r"] = "|cffa0a0a0%sde %gx %s: %s%s%s%s|r"
  L[" (%s each)"] = " (%s c/u)"
  L["(vendor)"] = "(vendedor)"
  L["(crafted)"] = "(fabricado)"
  L["Makes no item (e.g. an enchant); not priced."] = "No crea ningún objeto (p. ej. un encantamiento); sin precio."
  L["|cffa0a0a0Auction materials are priced from every auction seen of them, cheapest first (the oldest %s ago).|r"] =
    "|cffa0a0a0Los materiales de subasta se valoran con todas sus subastas vistas, de la más barata a la más cara " ..
    "(la más antigua, de hace %s).|r"
  L["%d of %d %s (%s)"] = "%d de %d %s (%s)"
  L["You have: %s. The shopping list leaves them out."] = "Tienes: %s. La lista de compras los deja fuera."
  L["|cffa0a0a0Only the lowest price known for %s: select it in Auctionator's search results, or do a full scan " ..
    "with \"alternate slower scan mode\" on, to price every auction.|r"] =
    "|cffa0a0a0Solo se conoce el precio más bajo de %s: selecciónalo en los resultados de búsqueda de Auctionator, " ..
    "o haz un escaneo completo con el \"modo de escaneo alternativo\" activado, para valorar todas las subastas.|r"
  L["Batch sizes: none makes a profit"] = "Tamaños de lote: ninguno da beneficio"
  L["Batch sizes"] = "Tamaños de lote"
  L["Batch sizes: worth buying up to %d craft"] = "Tamaños de lote: vale la pena comprar hasta %d fabricación"
  L["Batch sizes: worth buying up to %d crafts"] = "Tamaños de lote: vale la pena comprar hasta %d fabricaciones"
  L["Batch sizes: best %d craft"] = "Tamaños de lote: el mejor, %d fabricación"
  L["Batch sizes: best %d crafts"] = "Tamaños de lote: el mejor, %d fabricaciones"
  L["|cffa0a0a0What each craft costs as the cheaper auctions run out, and the batch's profit up to there.|r"] =
    "|cffa0a0a0Lo que cuesta cada fabricación a medida que se acaban las subastas baratas, y el beneficio del lote " ..
    "hasta ahí.|r"
  L["|cffffd100How many will sell isn't known (%s): this is only how far the materials are worth buying.|r"] =
    "|cffffd100No se sabe cuántos se venderán (%s): esto solo dice hasta dónde vale la pena comprar los materiales.|r"
  L["AHledger has no sales of it"] = "AHledger no tiene ventas suyas"
  L["sales data needs AHledger"] = "los datos de ventas necesitan AHledger"
  L["|cffa0a0a0  and %d more|r"] = "|cffa0a0a0  y %d más|r"
  L[" (%s %s to %s)"] = " (%s de %s a %s)"
  L["  |cffff4040%s: %s each%s, more than the %s one sells for|r"] =
    "  |cffff4040%s: %s c/u%s, más de los %s por los que se vende uno|r"
  L["  %s%s: %s each%s, profit %s%s"] = "  %s%s: %s c/u%s, beneficio %s%s"
  L[" (up to here)|r"] = " (hasta aquí)|r"
  L[" (best)|r"] = " (el mejor)|r"
  L["Stops at %d: the next craft costs %d%% more (%s %s to %s)."] =
    "Para en %d: la siguiente fabricación cuesta un %d%% más (%s de %s a %s)."
  L["Stops at %d: the next craft makes %s, under the %d%% it needs (%d%% of the first craft's %d%%, at least %d%%)."] =
    "Para en %d: la siguiente fabricación gana %s, menos del %d%% que necesita (el %d%% del %d%% de la primera, al " ..
    "menos un %d%%)."
  L["less"] = "menos"
  L["Stops at %d: what your gold buys (%s)."] = "Para en %d: lo que compra tu oro (%s)."
  L["Stops at %d: the materials your last scan listed."] = "Para en %d: los materiales en venta en tu último escaneo."
  L["Stops at %d: what sells in %s days%s, at AHledger's pace."] =
    "Para en %d: lo que se vende en %s días%s, al ritmo de AHledger."
  L["Stops at %d, the most crafts TiboCraftProfit works out."] =
    "Para en %d, el máximo de fabricaciones que calcula TiboCraftProfit."
  L["No best size: one craft makes %d%%, under the least %d%% set in Settings, Prices."] =
    "Sin mejor tamaño: una fabricación gana un %d%%, menos del mínimo del %d%% fijado en Ajustes, Precios."
  L["Your gold (%s) doesn't pay for one craft."] = "Tu oro (%s) no paga una fabricación."
  L["Not one craft's worth of %s sells in %s days (AHledger's pace)."] =
    "Ni lo de una fabricación de %s se vende en %s días (ritmo de AHledger)."
  L["Not one craft's worth sells in %s days (AHledger's pace)."] =
    "Ni lo de una fabricación se vende en %s días (ritmo de AHledger)."
  L["Its materials cost the same at any size: only their lowest auction is known (Scan materials prices every " ..
    "auction), or vendors sell them."] =
    "Sus materiales cuestan lo mismo con cualquier tamaño: solo se conoce su subasta más barata (Buscar materiales " ..
    "valora todas las subastas), o los venden vendedores."
  L["One craft's sale counts for %s, not today's %s: a price more than %d%% over the usual may not hold for a batch."] =
    "La venta de una fabricación cuenta por %s, no por los %s de hoy: un precio más de un %d%% por encima del " ..
    "habitual puede no mantenerse para un lote."
  L["Disenchant, each of %d"] = "Desencantar, cada uno de los %d"
  L["  %s%% %s%s: %s each%s"] = "  %s%% %s%s: %s c/u%s"
  L["  |cffa0a0a0(Safe: the vendor's %s, it doesn't sell fast)|r"] =
    "  |cffa0a0a0(Segura: los %s del vendedor, no se vende rápido)|r"
  L["  |cffa0a0a0(Safe: %s)|r"] = "  |cffa0a0a0(Segura: %s)|r"
  L["Needs Enchanting %d, %s: %s"] = "Necesita Encantamiento %d, %s: %s"
  L["binds on pickup, so whoever crafts it disenchants it"] =
    "se liga al recogerlo, así que lo desencanta quien lo fabrique"
  L["binds on equip, so any of your characters can"] =
    "se liga al equiparlo, así que puede cualquiera de tus personajes"
  L["binding not known yet"] = "aún no se sabe cómo se liga"
  L["|cff40c040%s can|r"] = "|cff40c040%s puede|r"
  L["%s crafts it, with Enchanting %d"] = "lo fabrica %s, con Encantamiento %d"
  L["none of your characters knows the recipe"] = "ninguno de tus personajes conoce la receta"
  L["your best, %s, has Enchanting %d"] = "tu mejor personaje, %s, tiene Encantamiento %d"
  L["none of your characters has Enchanting"] = "ninguno de tus personajes tiene Encantamiento"
  L["Disenchant profit: %s%s"] = "Beneficio al desencantar: %s%s"
  L["  |cff40c040(better than selling)|r"] = "  |cff40c040(mejor que venderlo)|r"
  L["Trainer: learn level unknown (visit a trainer to record it)"] =
    "Instructor: nivel para aprenderla desconocido (visita a un instructor para registrarlo)"
  L["Trainer: learn at skill %s (needs %d more skill)"] = "Instructor: se aprende con habilidad %s (te faltan %d)"
  L["Trainer: learn at skill %s"] = "Instructor: se aprende con habilidad %s"
  L["  Training: %s%s, %s"] = "  Entrenamiento: %s%s, %s"
  L[" (SkillUp Forever, before discounts)"] = " (SkillUp Forever, sin descuentos)"
  L["paid back after %d craft"] = "se recupera tras %d fabricación"
  L["paid back after %d crafts"] = "se recupera tras %d fabricaciones"
  L["not paid back at these prices"] = "no se recupera a estos precios"
  L["Probably a trainer: learn level unknown (visit a trainer to record it)"] =
    "Probablemente un instructor: nivel para aprenderla desconocido (visita a un instructor para registrarlo)"
  L["Source unknown; the game data looks incomplete, so it may not be obtainable"] =
    "Origen desconocido; los datos del juego parecen incompletos, así que puede que no se pueda conseguir"
  L["vendor %s"] = "vendedor %s"
  L["vendor (limited) %s"] = "vendedor (limitado) %s"
  L["%s: learn at skill %d, %s"] = "%s: se aprende con habilidad %d, %s"
  L["  |cffa0a0a0(where from SkillUp Forever)|r"] = "  |cffa0a0a0(origen según SkillUp Forever)|r"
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
  L["/tcp path - level Enchanting and your other profession together, from SkillUp Forever's routes"] =
    "/tcp path - sube Encantamiento y tu otra profesión a la vez, con las rutas de SkillUp Forever"
  L["/tcp tooltip - show or hide craft costs and disenchant values in item tooltips"] =
    "/tcp tooltip - muestra u oculta costes de fabricación y valores de desencantamiento en los tooltips de objetos"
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
  L["|cffffd100TiboCraftProfit:|r its data is from client build %d, and your game is %s. It takes vendor prices and " ..
    "your recipes' materials from the game; skill levels and other recipes may be out of date until TiboCraftProfit " ..
    "is updated."] =
    "|cffffd100TiboCraftProfit:|r sus datos son de la versión %d del cliente, y tu juego es la %s. Toma del juego " ..
    "los precios de los vendedores y los materiales de tus recetas; los niveles de habilidad y otras recetas pueden " ..
    "estar desfasados hasta que se actualice TiboCraftProfit."

  -- Flow.lua
  L["disenchanting what you crafted"] = "desenc. lo fabricado"
  L["disenchanting what you bought"] = "desenc. lo comprado"
  L["disenchanting what you had"] = "desenc. lo que tenías"
  L["not bought or made since"] = "anterior al registro"
  L["bought"] = "comprado"
  L["crafted"] = "fabricado"
  L["Sold %d for %s, after the auction house's cut (%s each)."] =
    "Vendidos %d por %s, tras la comisión de la casa de subastas (%s c/u)."
  L["They cost %s (%s each), oldest first%s."] = "Costaron %s (%s c/u), los más antiguos primero%s."
  L[", part of it estimated"] = ", en parte estimado"
  L["Loss"] = "Pérdida"
  L[", %d%% of what they cost"] = ", el %d%% de lo que costaron"
  L["No cost known: TiboCraftProfit didn't see these bought or made since it began recording."] =
    "Coste desconocido: TiboCraftProfit no los vio comprar ni hacer desde que empezó a registrar."
  L["Sold %d to vendors for %s (%s each)."] = "Vendidos %d a vendedores por %s (%s c/u)."
  L["Deposits lost on auctions that came back: %s."] = "Depósitos perdidos en subastas devueltas: %s."
  L["Written off: %d."] = "Dados de baja: %d."
  L["Lost: %s, the cost of what was written off or disenchanted for nothing%s."] =
    "Perdido: %s, lo que costó lo dado de baja o desencantado sin obtener nada%s."
  L["Sold from %s to %s; the latest:"] = "Vendido del %s al %s; lo último:"
  L["|cffa0a0a0Estimated: some materials weren't seen bought, so they count at their price when you crafted.|r"] =
    "|cffa0a0a0Estimado: no se vio comprar algunos materiales, así que cuentan a su precio de cuando fabricaste.|r"
  L["You have %d, which cost %s each on average%s."] = "Tienes %d, que costaron %s c/u de media%s."
  L["Today one sells for %s on the auction house, %s after the cut."] =
    "Hoy uno se vende por %s en la casa de subastas, %s tras la comisión."
  L["Sold at that, each makes %s: a margin of %d%%."] = "Vendido a ese precio, cada uno deja %s: un margen del %d%%."
  L["No auction price today."] = "Hoy no hay precio de subasta."
  L["List at %s or more each not to lose, after the cut."] = "Ponlo a %s c/u o más para no perder, tras la comisión."
  L["Last sold at %s each on %s."] = "Última venta a %s c/u el %s."
  L["Last came back unsold at %s each on %s, %s."] = "Última devolución sin vender a %s c/u el %s, %s."
  L["Last came back unsold at %s each on %s."] = "Última devolución sin vender a %s c/u el %s."
  L["%d more had no known cost: Profit leaves out the %s they sold for."] =
    "Otros %d no tenían coste conocido: el beneficio deja fuera los %s por los que se vendieron."
  L["By origin:"] = "Por origen:"
  L["%d left at %s each"] = "quedan %d a %s c/u"
  L["sold %d, profit %s"] = "vendidos %d, beneficio %s"
  L["sold %d"] = "vendidos %d"
  L["from %s"] = "de %s"

  -- Known.lua
  L["TiboCraftProfit: open your %s window first, then click the recipe again."] =
    "TiboCraftProfit: abre primero tu ventana de %s y luego vuelve a hacer clic en la receta."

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
  L["Forget the auctions TiboCraftProfit has seen on this realm? Batches are priced from Auctionator's lowest " ..
    "prices until a full scan, a search or Scan materials sees them again."] =
    "¿Olvidar las subastas que TiboCraftProfit ha visto en este reino? Los lotes se valoran con los precios más " ..
    "bajos de Auctionator hasta que un escaneo completo, una búsqueda o Buscar materiales las vea de nuevo."
  L["TiboCraftProfit's settings open beside its own window, so your other windows stay open."] =
    "Los ajustes de TiboCraftProfit se abren junto a su propia ventana, así que tus otras ventanas siguen abiertas."
  L["Open TiboCraftProfit settings"] = "Abrir los ajustes"
  L["None"] = "Ninguno"
  L["%d rank"] = "%d rango"
  L["%d ranks"] = "%d rangos"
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
    "a first craft making 22% stops when the next makes under 11%."] =
    "Mejor lote también para cuando la siguiente fabricación ganaría menos que esta parte del margen de la primera: " ..
    "con 50, si la primera gana un 22% para cuando la siguiente gana menos de un 11%."
  L["Saved auctions"] = "Subastas guardadas"
  L["Every auction TiboCraftProfit has seen of each material, to price batches cheapest first. Forget them if they " ..
    "look out of date."] =
    "Cada subasta que TiboCraftProfit ha visto de cada material, para valorar los lotes de la más barata a la más " ..
    "cara. Olvídalas si parecen desfasadas."
  L["Forget %d material"] = "Olvidar %d material"
  L["Forget %d materials"] = "Olvidar %d materiales"
  L["None saved"] = "Ninguna guardada"
  L["Legacy perks"] = "Ventajas de Legacy"
  L["Cooking crafts get a 10% chance per rank of an extra item, counted in their profit. Set it to see what the " ..
    "perk would earn before taking it, or to the ranks you have."] =
    "Las recetas de Cocina tienen un 10% de probabilidad por rango de un objeto extra, contado en su beneficio. " ..
    "Ajústalo para ver lo que ganaría la ventaja antes de cogerla, o a los rangos que tienes."
  L["Vendors charge 5% less per rank: counted in vendor materials and patterns. Set it to see what the perk would " ..
    "save before taking it, or to the ranks you have."] =
    "Los vendedores cobran un 5% menos por rango: contado en los materiales y recetas de vendedor. Ajústalo para " ..
    "ver lo que ahorraría la ventaja antes de cogerla, o a los rangos que tienes."
  L["Shopping list: skip what you hold"] = "Lista de compras: sin lo que tienes"
  L["Selling pace (with AHledger)"] = "Ritmo de venta (con AHledger)"
  L["Stock colors, in days"] = "Colores de Stock, días"
  L["The Stock column: days for what's listed of an item, plus your batch, to sell at AHledger's estimated sales: " ..
    "green under the first, white under the second, yellow under the third, grey beyond. Sell: Safe counts the AH " ..
    "only for green."] =
    "La columna Stock: días para que se venda lo que hay en venta de un objeto, más tu lote, según las ventas " ..
    "estimadas de AHledger: verde por debajo del primero, blanco del segundo, amarillo del tercero, gris por " ..
    "encima. Venta: segura solo cuenta la subasta en verde."
  L["Usual price over 30 days"] = "Precio habitual de 30 días"
  L["AHledger's median over 30 days instead of 7: steadier, but slower to follow a real change in price."] =
    "La mediana de AHledger de 30 días en vez de 7: más estable, pero más lenta en seguir un cambio real de precio."
  L["Inflated price, % above usual"] = "Precio inflado, % sobre el habitual"
  L["An auction price this far above AHledger's usual one gets a red ^, Sell: Safe counts the vendor, and Best " ..
    "batch counts the sale at no more than it."] =
    "Un precio de subasta así de por encima del habitual de AHledger lleva un ^ rojo, Venta: segura cuenta el " ..
    "vendedor, y Mejor lote cuenta la venta como mucho a ese precio."
  L["Safe price"] = "Precio seguro"
  L["The most Sell: Safe counts for an item that sells fast, when Auctionator's price is higher: lower ones are " ..
    "safer against a price that swings."] =
    "Lo máximo que cuenta Venta: segura para un objeto que se vende rápido, cuando el precio de Auctionator es " ..
    "mayor: los más bajos son más seguros ante un precio que oscila."
  L["Whether the Crafts and Disenchant tabs show this column. A hidden column's room goes to the recipe's name, " ..
    "which always shows. Cost, Sells for and Time start hidden: a recipe's details give them."] =
    "Si las pestañas Fabricaciones y Desencantar muestran esta columna. El espacio de una columna oculta pasa al " ..
    "nombre de la receta, que siempre se muestra. Coste, Venta y Tiempo empiezan ocultas: las dan los " ..
    "detalles de la receta."
  L["Disenchanting"] = "Desencantamiento"
  L["The Disenchant tab, the Disenchant from AH filter and the Disenchant part of a recipe's details."] =
    "La pestaña Desencantar, el filtro Para desencantar y la parte Desencantar de los detalles de una receta."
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
  L["not installed"] = "no instalado"
  L["Window"] = "Ventana"
  L["Minimap button"] = "Botón del minimapa"
  L["The button on the minimap's edge: a click opens the window, a right-click these settings. On all your " ..
    "characters."] =
    "El botón del borde del minimapa: un clic abre la ventana, un clic derecho estos ajustes. En todos tus personajes."
  L["Craft and disenchant value in tooltips"] = "Coste y desencantamiento en los tooltips"
  L["Craft cost and disenchant value in item tooltips; hold Shift for each disenchant material with its chance and " ..
    "price. On all your characters."] =
    "Coste de fabricación y valor de desencantamiento en los tooltips de objetos; mantén Mayús para ver cada " ..
    "material de desencantamiento con su probabilidad y precio. En todos tus personajes."
  L["Other addons"] = "Otros addons"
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
  L["SkillUp Forever gives the first %d recipes of a route: type /tcp path again once you're past these."] =
    "SkillUp Forever da las primeras %d recetas de una ruta: vuelve a escribir /tcp path cuando las hayas pasado."
  L["TiboCraftProfit: /tcp path needs SkillUp Forever, which plans each profession's route."] =
    "TiboCraftProfit: /tcp path necesita SkillUp Forever, que planea la ruta de cada profesión."
  L["TiboCraftProfit: SkillUp Forever is still loading, try again in a moment."] =
    "TiboCraftProfit: SkillUp Forever aún se está cargando, inténtalo de nuevo en un momento."
  L["TiboCraftProfit: SkillUp Forever didn't give its routes."] = "TiboCraftProfit: SkillUp Forever no dio sus rutas."
  L["TiboCraftProfit: /tcp path is for a character with Enchanting and a profession that crafts gear."] =
    "TiboCraftProfit: /tcp path es para un personaje con Encantamiento y una profesión que fabrica equipo."
  L["%s %d to %d, Enchanting %d to %d"] = "%s de %d a %d, Encantamiento de %d a %d"
  L["Profession path"] = "Ruta de profesiones"
  L["%s. SkillUp Forever's routes to the targets on its route page, crossed by TiboCraftProfit with today's prices " ..
    "each time you type /tcp path or SkillUp's routes change. Not counting what you hold."] =
    "%s. Las rutas de SkillUp Forever a los objetivos de su página de rutas, cruzadas por TiboCraftProfit con los " ..
    "precios de hoy al escribir /tcp path o cuando cambian las rutas de SkillUp. Sin contar lo que tienes."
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
  L["  Profit (auction house)"] = "  Beneficio (casa de subastas)"
  L["TiboCraftProfit: disenchant values and craft costs in item tooltips on"] =
    "TiboCraftProfit: valores de desencantamiento y costes de fabricación en los tooltips de objetos activados"
  L["TiboCraftProfit: disenchant values and craft costs in item tooltips off; /tcp tooltip to turn it back on"] =
    "TiboCraftProfit: valores de desencantamiento y costes de fabricación en los tooltips de objetos desactivados; " ..
    "/tcp tooltip para volver a activarlos"

  -- UI.lua
  L["Favorites"] = "Favoritas"
  L["Known only"] = "Solo conocidas"
  L["Known by my characters"] = "De mis personajes"
  L["Known + available"] = "Disponibles"
  L["All recipes"] = "Todas las recetas"
  L["Disenchant from AH"] = "Para desencantar"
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
  L["Days for what's listed of the item, plus your batch, to sell, from AHledger's sales. Green: fast. White: " ..
    "steady. Yellow: slow. Grey: barely sells. Red: its price is far above the usual, so that pace may not hold."] =
    "Días para que se venda lo que hay en venta del objeto, más tu lote, según las ventas de AHledger. Verde: " ..
    "rápido. Blanco: a buen ritmo. Amarillo: despacio. Gris: apenas se vende. Rojo: su precio está muy por encima " ..
    "del habitual, así que ese ritmo puede no mantenerse."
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
    "who. On this tab Stock and Conf are for the main material it disenchants into."] =
    "La habilidad de Encantamiento que pide desencantarlo, cuando es más que tenerla, y luego si el objeto se liga " ..
    "al recogerlo (BoP) o al equiparlo (BoE): en verde cuando uno de tus personajes puede desencantarlo. Selecciona " ..
    "la receta para ver quién. En esta pestaña Stock y Conf son del material principal que da al desencantarlo."
  L["Skill"] = "Habilidad"
  L["\"known\", or where to learn it and the skill that takes: trainer 40, pattern 15. A book: your skill is enough " ..
    "to learn it from its trainer (dim: not yet). A coin: its pattern was on the auction house in Auctionator's " ..
    "last full scan (dim: only seen before). With Known by my characters, who knows it."] =
    "\"conocida\", o dónde aprenderla y la habilidad que pide: instructor 40, receta 15. Un libro: tu habilidad " ..
    "basta para aprenderla de su instructor (atenuado: aún no). Una moneda: su receta estaba en la casa de subastas " ..
    "en el último escaneo completo de Auctionator (atenuada: solo se vio antes). Con De mis personajes, quién la " ..
    "conoce."
  L["Cost"] = "Coste"
  L["Buy for"] = "Comprar por"
  L["What the materials cost: auction materials from the cheapest auctions seen, vendor materials at the vendor's " ..
    "price."] =
    "Lo que cuestan los materiales: los de subasta según las subastas más baratas vistas, los de vendedor a su precio."
  L["Sells for"] = "Venta"
  L["What the crafted items sell for, after the auction house's cut. Red v: a vendor pays more. Red ^: over %s%% " ..
    "above what it usually sells for (with AHledger). (vendor): counted as sold to a vendor. (DE): disenchanted, " ..
    "and its materials sold."] =
    "Lo que se sacan los objetos fabricados, tras la comisión de la casa de subastas. v rojo: un vendedor paga más. " ..
    "^ rojo: más de un %s%% por encima de lo que suele venderse (con AHledger). (vendedor): contado como vendido a " ..
    "un vendedor. (des.): desencantado, y sus materiales vendidos."
  L["Favorite star"] = "Estrella de favorita"
  L["Conf (how sure the profit is)"] = "Conf (lo seguro que es el beneficio)"
  L["% (margin)"] = "% (margen)"
  L["Gives (Disenchant from AH)"] = "Resultado (para desencantar)"
  L["Enchanting (Disenchant tab)"] = "Encantamiento (pestaña Desencantar)"
  L["Upgrades"] = "Mejoras"
  L["Flow"] = "Flujo"
  L["Gain"] = "Ganancia"
  L["Per gold"] = "Por oro"
  L["Slot"] = "Ranura"
  L["%s |cffa0a0a0(random)|r"] = "%s |cffa0a0a0(aleatorio)|r"
  L["For"] = "Para"
  L["From"] = "Origen"
  L["AH"] = "Subasta"
  L["%s (learn)"] = "%s (aprender)"
  L["Price"] = "Precio"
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
  L["What the ones sold in the period made, all of them: what they sold for after the cut, less what they cost, " ..
    "oldest first. ?: no cost known: sold without being bought or made since recording began. Deposits lost and " ..
    "what was written off, and whether part of the cost is an estimate: in its details."] =
    "Lo que dejaron los vendidos en el periodo, todos ellos: por cuánto se vendieron tras la comisión, menos lo que " ..
    "costaron, los más antiguos primero. ?: coste desconocido: vendido sin haberse comprado ni hecho desde que " ..
    "empezó el registro. Depósitos perdidos y lo dado de baja, y si parte del coste es una estimación: en sus " ..
    "detalles."
  L["Bought or sold (as %s logged it) but not in the flow: no recipe or disenchant uses it, or you took it out. " ..
    "Select one to put it in."] =
    "Comprado o vendido (según lo registró %s) pero fuera del flujo: ninguna receta ni desencantamiento lo usa, o lo " ..
    "sacaste tú. Selecciona uno para meterlo."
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
  L["Show: sold"] = "Ver: vendidos"
  L["Show: in stock"] = "Ver: en stock"
  L["Show: everything"] = "Ver: todo"
  L["Show: not in the flow"] = "Ver: fuera del flujo"
  L["Period"] = "Periodo"
  L["What Sold and Profit count, and the totals in the status bar: everything since recording began, or only the " ..
    "last 7 or 30 days. What you have, what it cost, today's prices and the last sale and return are always as " ..
    "they are now."] =
    "Lo que cuentan Vendidos y Beneficio, y los totales de la barra de estado: todo desde que empezó el registro, o " ..
    "solo los últimos 7 o 30 días. Lo que tienes, lo que costó, los precios de hoy y la última venta y devolución " ..
    "son siempre los de ahora."
  L["Which items to list. Sold: those sold in the period. In stock: those you still have some of. Everything: " ..
    "both, and what lost a deposit or was written off. Not in the flow: what you bought or sold that the flow " ..
    "leaves out, and what you took out, to put it in."] =
    "Qué objetos listar. Vendidos: los vendidos en el periodo. En stock: aquellos de los que aún te queda algo. " ..
    "Todo: ambos, y lo que perdió un depósito o se dio de baja. Fuera del flujo: lo que compraste o vendiste que el " ..
    "flujo deja fuera, y lo que sacaste tú, para meterlo."
  L["taken out of the flow"] = "sacado del flujo"
  L["not in the flow"] = "fuera del flujo"
  L["Bought %d for %s."] = "Comprados %d por %s."
  L["Sold %d for %s, after the auction house's cut."] = "Vendidos %d por %s, tras la comisión de la casa de subastas."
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
    "\n\nClick an item for its details. There you can take it out of the flow (gear you wear, what you don't " ..
    "sell), or write off what left without a sale (traded, used, destroyed): it stops counting as stock, and its " ..
    "cost as lost. Show: Not in the flow lists what you bought or sold that the flow leaves out, to put it in." ..
    "\n\nEach row is an item, its money for one of it but Profit: what one cost you on average, what one sells for " ..
    "today, the lowest price not to lose, the last sale and return. The status bar sums up your stock and the " ..
    "period. Point at a column's title for what it means. Not counted: Cooking's extra items."] =
    "Lo que de verdad ganó cada venta, primero en entrar, primero en salir. Lo que compras entra en tu stock a su " ..
    "precio; una fabricación pasa el coste de sus materiales a lo que crea, un desencantamiento a lo que da, y una " ..
    "venta se lleva primero lo más antiguo. Tus personajes de un reino comparten un mismo stock, así que enviarse " ..
    "correo entre ellos no cambia nada.\n\nTiboCraftProfit registra tus fabricaciones y desencantamientos (en cada " ..
    "personaje en que está cargado); las compras, ventas, depósitos y devoluciones vienen de %s, al abrir el " ..
    "correo. No cuenta nada de antes de empezar a registrar.\n\nHaz clic en un objeto para ver sus detalles. Allí " ..
    "puedes sacarlo del flujo (equipo que llevas, lo que no vendes), o dar de baja lo que salió sin venderse " ..
    "(comerciado, usado, destruido): deja de contar como stock, y su coste cuenta como perdido. Ver: fuera del " ..
    "flujo lista lo que compraste o vendiste que el flujo deja fuera, para meterlo.\n\nCada fila es un objeto, su " ..
    "dinero por unidad salvo el beneficio: lo que te costó uno de media, por cuánto se vende hoy, el precio más " ..
    "bajo para no perder, la última venta y devolución. La barra de estado resume tu stock y el periodo. Pasa el " ..
    "ratón por el título de una columna para ver qué significa. No se cuentan: los objetos extra de Cocina."
  L["Write off how many, oldest first? You have %d."] = "¿Cuántos dar de baja, los más antiguos primero? Tienes %d."
  L["Put in the flow"] = "Meter en el flujo"
  L["Count this item's purchases and sales in the flow from now on, those since recording began included."] =
    "Contar en el flujo las compras y ventas de este objeto a partir de ahora, incluidas las de desde que empezó " ..
    "el registro."
  L["Take out of the flow"] = "Sacar del flujo"
  L["For what isn't for selling: gear you wear, what you use. Its purchases and sales stop counting and its row " ..
    "goes; crafts still use it. Show: Not in the flow lists it, to put it back in."] =
    "Para lo que no es para vender: equipo que llevas, lo que usas. Sus compras y ventas dejan de contar y su fila " ..
    "desaparece; las fabricaciones lo siguen usando. Ver: fuera del flujo lo lista, para volver a meterlo."
  L["For stock that left without a sale: traded, mailed away, used, destroyed. It stops counting as stock, and " ..
    "its cost counts as lost. Asks how many first."] =
    "Para stock que salió sin venderse: comerciado, enviado por correo, usado, destruido. Deja de contar como " ..
    "stock, y su coste cuenta como perdido. Antes pregunta cuántos."
  L["Nothing of it is left to write off."] = "No queda nada de él que dar de baja."
  L["Undo the last write-off (%d)"] = "Deshacer la última baja (%d)"
  L["Taken out"] = "Sacado"
  L["Not used"] = "Sin uso"
  L["%d items you bought or sold that the flow leaves out, or that you took out. Select one to put it in."] =
    "%d objetos que compraste o vendiste y el flujo deja fuera, o que sacaste tú. Selecciona uno para meterlo."
  L["In stock: %s at cost, worth %s today after the cut."] = "En stock: %s a su coste, valen %s hoy tras la comisión."
  L["%s: sold for %s, profit %s, net %s."] = "%s: vendido por %s, beneficio %s, neto %s."
  L["%s went on deposits lost, write-offs and crafts that make no item."] =
    "%s se fueron en depósitos perdidos, bajas y fabricaciones que no dan objeto."
  L["Recording since %s."] = "Registrando desde el %s."
  L["%s is in the flow now."] = "%s ya está en el flujo."
  L["%s is out of the flow. Show: Not in the flow lists it, to put it back in."] =
    "%s está fuera del flujo. Ver: fuera del flujo lo lista, para volver a meterlo."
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
  L["Wrote off %d %s: their cost counts as lost. Its details, under Show: everything, can undo it."] =
    "Dados de baja %d %s: su coste cuenta como perdido. Sus detalles, en Ver: todo, pueden deshacerlo."
  L["They stop counting as stock, and what they cost counts as lost, taken from the period's net in the status " ..
    "bar. Undo the last write-off takes it back."] =
    "Dejan de contar como stock, y lo que costaron cuenta como perdido, restado del neto del periodo en la barra de " ..
    "estado. Deshacer la última baja lo anula."
  L["All upgrades"] = "Todas las mejoras"
  L["Best per slot: gain"] = "Por ranura: ganancia"
  L["Best per slot: per gold"] = "Por ranura: por oro"
  L["%s x%d"] = "%s x%d"
  L["%s total"] = "%s total"
  L["Click to sort."] = "Clic para ordenar."
  L["Click to sort. Right-click to show it for the whole batch."] =
    "Clic para ordenar. Clic derecho para verlo para todo el lote."
  L["Click to sort. Right-click to show it per craft."] = "Clic para ordenar. Clic derecho para verlo por fabricación."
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
  L["All characters"] = "Todos los pjs"
  L["All slots"] = "Ranura: todas"
  L["Filter"] = "Filtro"
  L["Which recipes to list. Known only: the ones this character knows. Known by my characters: your other " ..
    "characters' too (each one is added when you log in on it). Known + available: also the ones you can learn now, " ..
    "from a trainer or a pattern on sale. All recipes: every recipe in the game. Favorites: the ones you starred. " ..
    "Disenchant from AH (enchanters): gear on the auction house worth more disenchanted than it costs."] =
    "Qué recetas mostrar. Solo conocidas: las que conoce este personaje. De mis personajes: también las de tus " ..
    "otros personajes (cada uno se añade al entrar con él). Disponibles: también las que puedes aprender ya, de un " ..
    "instructor o de una receta en venta. Todas las recetas: todas las del juego. Favoritas: las que marcaste con " ..
    "la estrella. Para desencantar (encantadores): equipo de la casa de subastas que vale más desencantado de lo " ..
    "que cuesta."
  L["Profession"] = "Profesión"
  L["Sell (Crafts tab)"] = "Venta (Fabricaciones)"
  L["Where the crafted items are sold, for Sells for and Profit. AH: at the lowest auction, after the cut. Vendor: " ..
    "to a vendor. Highest: whichever pays more. Safe (with AHledger): the auction house only for items that sell " ..
    "fast, at no more than their usual price; else the vendor."] =
    "Dónde se venden los objetos fabricados, para Venta y Beneficio. Subasta: a la subasta más barata, tras la " ..
    "comisión. Vendedor: a un vendedor. Mejor: el que pague más. Segura (con AHledger): la casa de subastas solo " ..
    "para objetos que se venden rápido, como mucho a su precio habitual; si no, el vendedor."
  L["Sell (Disenchant tab)"] = "Venta (Desencantar)"
  L["What the materials each craft disenchants into count for. AH: their lowest auction, after the cut. Safe (with " ..
    "AHledger): the auction house only when they sell fast, at no more than their usual price; else the vendor."] =
    "Por cuánto cuentan los materiales que da cada fabricación al desencantarla. Subasta: su subasta más barata, " ..
    "tras la comisión. Segura (con AHledger): la casa de subastas solo cuando se venden rápido, como mucho a su " ..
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
    "AHledger). A recipe's details say which, and where its materials get dearer."] =
    "Lo grande que es el lote de cada receta: un número de fabricaciones, tantas como compre cierto oro, las menos " ..
    "que ganen cierto oro, o Mejor lote: dónde dejar de comprar, lo primero de: una fabricación más que cueste un " ..
    "%d%% más que la anterior (un salto de precio), la siguiente fabricación ganando menos del %d%% del margen de " ..
    "la primera o un %d%% (todo se ajusta en Ajustes, Precios), tu oro, los materiales en venta, y en la casa de " ..
    "subastas lo que se vende en los días de buen ritmo de Stock (con AHledger). Los detalles de una receta dicen " ..
    "cuál, y dónde se encarecen sus materiales."
  L["Profitable only"] = "Solo rentables"
  L["Skill-ups only"] = "Solo suben habilidad"
  L["Confident only"] = "Solo fiables"
  L["Character"] = "Personaje"
  L["Max gold"] = "Oro máx."
  L["Recipes"] = "Recetas"
  L["Best per slot"] = "Mejor por ranura"
  L["Cheapest way"] = "Forma más barata"
  L["Any armor type"] = "Cualquier armadura"
  L["trainer"] = "instructor"
  L["pattern"] = "receta"
  L["trainer?"] = "instructor?"
  L["drop"] = "botín"
  L["vendor"] = "vendedor"
  L["quest"] = "misión"
  L["world"] = "mundo"
  L["known"] = "conocida"
  L["learn"] = "aprender"
  L["No auction price addon is loaded: install Auctionator, which TiboCraftProfit takes every price from."] =
    "No hay ningún addon de precios de subasta cargado: instala Auctionator, del que TiboCraftProfit saca todos " ..
    "los precios."
  L["Open the auction house and run an Auctionator scan: TiboCraftProfit takes every price from it."] =
    "Abre la casa de subastas y haz un escaneo con Auctionator: TiboCraftProfit saca de él todos los precios."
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
  L["Each row is a recipe: what its materials cost, what it sells for and the profit left, at your last Auctionator " ..
    "scan's prices."] =
    "Cada fila es una receta: lo que cuestan sus materiales, por cuánto se vende y el beneficio que queda, a los " ..
    "precios de tu último escaneo de Auctionator."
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
  L["Every way to upgrade your characters' gear: buying it on the auction house today, or crafting it (who crafts " ..
    "it, and with Known + available, recipes they can learn now). The gains are Forever Leveling BiS's, for each " ..
    "character's main spec over what it wore at its last login: log in on one to add or update it. Best per slot " ..
    "shows the path: the biggest gain in each slot (the hands are one), or the most gain per gold. Cheapest way: " ..
    "for an item you can buy or craft, only the cheaper (crafting stays when it gives skill). Point at an item for " ..
    "its tooltip; click one to search for it on the auction house, or to open a recipe you know."] =
    "Todas las formas de mejorar el equipo de tus personajes: comprarlo hoy en la casa de subastas, o fabricarlo " ..
    "(quién lo fabrica y, con Disponibles, recetas que pueden aprender ya). Las ganancias son las de Forever " ..
    "Leveling BiS, para la especialización principal de cada personaje sobre lo que llevaba en su último inicio de " ..
    "sesión: entra con uno para añadirlo o actualizarlo. Mejor por ranura muestra el camino: la mayor ganancia en " ..
    "cada ranura (las manos son una), o la mayor ganancia por oro. Forma más barata: para un objeto que puedes " ..
    "comprar o fabricar, solo lo más barato (fabricarlo se queda si da habilidad). Pasa el ratón por un objeto para " ..
    "ver su tooltip; haz clic en uno para buscarlo en la casa de subastas, o para abrir una receta que conoces."
  L["Gear on the auction house worth more disenchanted than its price, from your last Auctionator scan. Select an " ..
    "item for what it disenchants into; with the auction house open, clicking it also searches for it."] =
    "Equipo de la casa de subastas que vale más desencantado que su precio, según tu último escaneo de Auctionator. " ..
    "Selecciona un objeto para ver lo que da al desencantarlo; con la casa de subastas abierta, hacer clic en él " ..
    "también lo busca."
  L["Stop (%d/%d)"] = "Parar (%d/%d)"
  L["Scan materials"] = "Buscar materiales"
  L[" Craft materials: cheapest, for %s (best gold/h in Settings, Prices)."] =
    " Hacer materiales: más barato, por %s (mejor oro/h en Ajustes, Precios)."
  L["seen by %s today"] = "vistos hoy por %s"
  L["Purchases and sales come from %s, which isn't loaded."] = "Las compras y ventas vienen de %s, que no está cargado."
  L["Recording starts at your next login."] = "El registro empieza en tu próximo inicio de sesión."
  L["%s%d ways to upgrade%s. Gains for %s, as of each one's last login; prices %s."] =
    "%s%d formas de mejorar%s. Ganancias de %s, según el último inicio de sesión de cada uno; precios %s."
  L["Scoring your gear (%d/%d)... "] = "Puntuando tu equipo (%d/%d)... "
  L[" (%d more hidden by the filters)"] = " (%d más ocultas por los filtros)"
  L["no character yet (scored a few seconds after login)"] =
    "ningún personaje aún (se puntúa unos segundos tras entrar)"
  L["%d items worth more disenchanted than their auction price, %s%s.%s"] =
    "%d objetos que valen más desencantados que su precio en subasta, %s%s.%s"
  L[" (%d more need more Enchanting skill)"] = " (%d más necesitan más habilidad de Encantamiento)"
  L[" Gives: green, your SkillUp Forever Enchanting route still needs it."] =
    " Resultado: en verde, tu ruta de Encantamiento de SkillUp Forever aún lo necesita."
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
  L["Other characters: %s (log in on one to add it). %s"] = "Otros personajes: %s (entra con uno para añadirlo). %s"
  L["No other characters yet (log in on one to add it). %s"] =
    "Aún no hay otros personajes (entra con uno para añadirlo). %s"
  L["The tab's filters, batches and prices, the selling pace, which columns and details the window shows, the " ..
    "other addons, the minimap button, the look of every Tibo window. Also /tcp config."] =
    "Los filtros de la pestaña, lotes y precios, el ritmo de venta, qué columnas y detalles muestra la ventana, los " ..
    "otros addons, el botón del minimapa, el aspecto de todas las ventanas Tibo. También /tcp config."
  L["Filters"] = "Filtros"
  L["Filters: %s"] = "Filtros: %s"
  L["This list has no more filters."] = "Esta lista no tiene más filtros."
  L["The tab's other filters, in a panel beside the window."] =
    "Los demás filtros de la pestaña, en un panel junto a la ventana."
  L["Changed, so they decide what's listed: %s."] = "Cambiados, así que deciden qué se muestra: %s."
  L["Search"] = "Buscar"
  L["For an item you can both buy and craft, only the cheaper way. Crafting stays when it gives the crafter skill."] =
    "Para un objeto que puedes comprar y también fabricar, solo la forma más barata. Fabricarlo se queda si da " ..
    "habilidad a quien lo fabrica."
  L["Also armor lighter than the wearer's class wears (cloth or leather for a paladin), whatever Forever Leveling " ..
    "BiS's Armor type is set to. Characters scored before this existed count only what BiS's setting let through: " ..
    "log in on them once."] =
    "También armadura más ligera que la que lleva la clase del personaje (tela o cuero para un paladín), sea cual " ..
    "sea el Tipo de armadura de Forever Leveling BiS. Los personajes puntuados antes de que esto existiera solo " ..
    "cuentan lo que dejaba pasar el ajuste de BiS: entra con ellos una vez."
  L["Remove from favorites"] = "Quitar de favoritas"
  L["Add to favorites"] = "Añadir a favoritas"
  L["|cffffd100TiboCraftProfit:|r couldn't create the shopping list: %s"] =
    "|cffffd100TiboCraftProfit:|r no se pudo crear la lista de compras: %s"
  L["Create an Auctionator shopping list with the materials for this recipe's batch. Materials you can make are " ..
    "replaced by what they're made from when making that many costs less than buying them. It also searches the " ..
    "crafted item and, on the Disenchant tab, what it disenchants into, to refresh their prices."] =
    "Crea una lista de compras de Auctionator con los materiales para el lote de esta receta. Los materiales que " ..
    "puedes hacer se cambian por aquello de lo que se hacen cuando hacer tantos cuesta menos que comprarlos. También " ..
    "busca el objeto fabricado y, en la pestaña Desencantar, lo que da al desencantarlo, para actualizar sus precios."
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
    "Auctionator meanwhile skips a material."] =
    "Con la casa de subastas abierta, busca todas las subastas de cada material de subasta de las recetas de la " ..
    "lista (y de los materiales que puedes hacer), para valorar los lotes con ellas. Más rápido que un escaneo " ..
    "completo; buscar en Auctionator mientras tanto se salta un material."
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
  L["Which crafted upgrades to list: from the recipes your characters know, or also from the ones they can learn now."] =
    "Qué mejoras fabricadas mostrar: de las recetas que conocen tus personajes, o también de las que pueden aprender " ..
    "ya."
  L["Only the best upgrade for each character's slot (the hands are one): the biggest gain, or the most gain per " ..
    "gold."] =
    "Solo la mejor mejora para cada ranura de cada personaje (las manos son una): la que más gana, o la que más gana " ..
    "por oro."
  L["Max gold (empty: no limit)"] = "Oro máx. (vacío: sin límite)"
  L["The most to pay for an upgrade, in gold: 2.5 is 2g 50s. Empty for no limit."] =
    "Lo máximo a pagar por una mejora, en oro: 2.5 son 2 de oro y 50 de plata. Vacío, sin límite."
  L["Set the tab's filters back to how they start, the ones in Filters too. Sell, Batch and the search stay."] =
    "Devuelve los filtros de la pestaña a como empiezan, también los de Filtros. Venta, Lote y la búsqueda se quedan."
  L["TiboCraftProfit: share your recordings"] = "TiboCraftProfit: comparte tus registros"
  L["Press Ctrl+C (Cmd+C on Mac) to copy, then post it as a comment on TiboCraftProfit's CurseForge page. It " ..
    "contains only trainer skill levels, merchant items and disenchant results you've seen."] =
    "Pulsa Ctrl+C (Cmd+C en Mac) para copiarlo y publícalo como comentario en la página de TiboCraftProfit en " ..
    "CurseForge. Solo contiene niveles de habilidad de instructor, objetos de mercader y resultados de desencantamiento que has visto."
  L["Create All:  |cffffffff%d|r craft  ·  |cffffffff~%s|r"] =
    "Crear todo:  |cffffffff%d|r fabricación  ·  |cffffffff~%s|r"
  L["Create All:  |cffffffff%d|r crafts  ·  |cffffffff~%s|r"] =
    "Crear todo:  |cffffffff%d|r fabricaciones  ·  |cffffffff~%s|r"
end
