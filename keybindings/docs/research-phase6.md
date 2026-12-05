# TiboRoleBind — Fase 6: macros según las guías

Fecha: 2026-11-25. Continúa [research-phase5.md](research-phase5.md).

Método: tres búsquedas en paralelo de guías de macros, por grupos de clases. Wowhead e Icy Veins devuelven 403 y no se usaron. Casi todas las guías de Forever avisan de que sus macros están escritas contra los datos del cliente y **no probadas en el juego**; las de Classic se marcan como tales. Las órdenes y condiciones se contrastaron con la wiki ([Macro commands](https://warcraft.wiki.gg/wiki/Macro_commands), [Macro conditionals](https://warcraft.wiki.gg/wiki/Macro_conditionals), [Secure command options](https://warcraft.wiki.gg/wiki/Secure_command_options)), que las documenta en general, no para Forever.

Fuentes: [RankedBoost Forever](https://rankedboost.com/world-of-warcraft/forever/macros/) (todas las clases), [kami-labs](https://kami-labs.fr/en/macros-wow-forever/), [classicwowforever.com](https://classicwowforever.com/macros/), [wowforeverguides.com](https://wowforeverguides.com/tools/macros/), [foreverwow.com](https://foreverwow.com/macros/priest/), [senseos.gg](https://senseos.gg/guides/wow-forever/macros/); de Classic, [Almar's Guides](https://almarsguides.com/wow/gettingstarted/classes/classic/rogue/macros/), [Warcraft Tavern](https://www.warcrafttavern.com/wow-classic/guides/hunter-macros-tips) y [noobtoboss](https://noobtoboss.com/wow-classic-mage-macros/).

## 1. Reglas que repiten las guías y cómo las aplica TiboRoleBind

| Regla | Qué resuelve | En TiboRoleBind |
|---|---|---|
| Varios `/cast` en una tecla | El juego lanza el primero que se pueda, más los que no gastan reutilización global | Opción `first`, solo donde lo hace una guía: Riposte antes de Sinister Strike (Classic), Judgement antes de los golpes del paladín, Maul con los golpes del oso, Feral Charge antes de Bash y Enrage antes de Frenzied Regeneration (Forever) |
| `/stopcasting` antes de cortes y emergencias | Sale al instante aunque estés lanzando otra cosa | Opción `stopcasting`: cortes con lanzamiento propio (Pummel, Counterspell, Silence, Earth Shock, Hammer of Justice) y botones de emergencia instantáneos |
| `/stopattack` con controles que se rompen con daño | El autoataque no rompe tu propio control | Opción `stopattack`: Gouge, Blind, Vanish, Intimidating Shout |
| Baile de actitudes del guerrero | En la actitud equivocada, la primera pulsación cambia y la segunda lanza | La actitud va como último candidato: `interrupt`, `mobility` y `opener` |
| `[combat]` / `[nocombat]` | Charge fuera de combate, Intercept dentro | Opción `cond`. También en el pánico del pícaro: Vanish solo en combate y fuera de sigilo, Stealth fuera de combate (como la macro de Almar's Guides, a petición del usuario) |
| `/cancelform` antes de hechizos de lanzador | Curas, raíces y bufos se rechazan en forma animal y en Ghost Wolf | Opción `cancelform`, limitada a cuando no hay un hechizo de esa forma para la tecla. En el druida solo en pánico, autocura, bufo y los huecos de Innervate y Remove Curse; no en Rejuvenation ni Entangling Roots, para que una pulsación accidental no quite la forma de oso |
| `!Hechizo` | Una segunda pulsación no desactiva lo que se alterna | Opción `toggle`: Prowl, aspectos, Ice Barrier, Mana Shield |
| `[nochanneling:Hechizo]` | Machacar la tecla no reinicia la canalización | Opción `channel`: Mind Flay, Arcane Missiles |
| `[@mouseover,harm,nodead][]` | Corta o controla al enemigo bajo el cursor sin cambiar de objetivo | Opción `mouseover = "harm"`: cortes y control largo |
| `[@mouseover,help,nodead][help,nodead][@player]` | Disipa o bendice al aliado bajo el cursor, si no al objetivo amistoso, si no a ti | Opción `mouseover = "help"`: Cleanse, Remove Curse, bendiciones, Innervate |
| `/petattack` con los hechizos de ataque | La mascota ataca lo mismo que tú | `petAttack` en cazador y brujo |
| Habilidades de mascota con `/cast` | Las guías lanzan Spell Lock por nombre | Opción `pet`: Spell Lock como `interrupt` del brujo |

El ajuste "Cursor primero" de la pestaña General apaga las dos variantes sobre el cursor.

## 2. Hallazgos propios de Forever

- **Judgement no gasta la reutilización global ni consume el sello** (RankedBoost; los sellos duran 30 s). La macro clásica "Judgement y volver a sellar" sobra; en cambio Judgement se añade delante de Holy Strike, Exorcism y Hammer of Wrath.
- **Fuera de la reutilización global según las guías de Forever**: Feral Charge, Growl, Enrage, Maul, Primal Bite (druida); Nature's Swiftness, Rage of the Farseer (chamán); Evasion, Vanish, Sprint (pícaro); Heroic Strike, Cleave, Taunt (guerrero); Rapid Fire, Raptor Strike (cazador); Presence of Mind e Inner Focus (según datos del cliente, sin probar).
- **Innervate y las curas del druida no se pueden lanzar en forma animal** en Forever; las curas del sacerdote se bloquean en Shadowform.
- **Un `/cast` sin rango lanza siempre el rango más alto conocido** (kami-labs), que es lo que hace TiboRoleBind.

**[TODO] Contradicción sin resolver.** La página [Making a macro](https://warcraft.wiki.gg/wiki/Making_a_macro) de la wiki dice que un lanzamiento fallido bloquea las líneas siguientes, salvo que el hechizo sea instantáneo y no gaste reutilización global; las guías dan por hecho que el siguiente `/cast` sale. Todo lo que usa `first` depende de esto. Prueba en el juego: en la pestaña Roles, guardar en un hueco libre la macro `/cast Kidney Shot` seguida de `/cast Sinister Strike` y pulsarla sin puntos de combo; si sale Sinister Strike, funciona.

Por la misma duda no se han aplicado dos ordenaciones propias que no venían de ninguna guía: Raptor Strike antes de Arcane Shot en el cazador y Fire Nova antes de Magma Totem en el chamán.

## 2b. Reutilizaciones largas protegidas

Criterio propio, a petición del usuario; no viene de una guía salvo la macro de Vanish. Una pulsación suelta no debe gastar una reutilización larga cuando no sirve. Las macros solo pueden comprobar combate, sigilo, forma y el tipo de objetivo (no la vida, las reutilizaciones ni los bufos), así que la regla es:

- **Defensivas y de pánico**: solo en combate (`[combat]`). Evasion; Shield Wall, Last Stand; Deterrence; Ice Block, Cold Snap; Divine Shield, Templar's Bulwark, Lay on Hands; Desperate Prayer; Frenzied Regeneration; Preparation.
- **Ofensivas**: solo con un enemigo vivo seleccionado (`[harm,nodead]`), para que valgan justo antes de abrir un combate. Adrenaline Rush, Cold Blood, Blade Flurry; Death Wish, Recklessness, Retaliation; Bestial Wrath, Rapid Fire, Intimidation; Arcane Power, Combustion, Presence of Mind; Rage of the Farseer; Blood Fury y Berserking.
- **Vanish**: en combate y fuera de sigilo; fuera de combate la tecla entra en Stealth.
- Cuando la condición no se cumple y el rol tiene un segundo hechizo sin reutilización, sale ese: el pánico del sacerdote es Flash Heal fuera de combate.

Sin proteger a propósito: movilidad (Sprint, Dash, Blink), que se usa fuera de combate; Bloodrage, que se pulsa antes de cargar; Evocation, que está en el rol de fuera de combate; Feign Death; y todo lo que ya exige un objetivo por sí mismo.

## 2c. Varita

- Fuente: warcraft.wiki.gg, páginas "Shoot", "Wand" y "Making a macro" (leídas el 2026-11-25).
- La tienen mago, sacerdote y brujo. Es un conmutador: repetir `/cast Shoot` la apaga; `/cast !Shoot` no (ejemplo literal de "Making a macro", comportamiento descrito desde el parche 2.3.2).
- Se corta sola al moverse o lanzar otro hechizo.
- ID 5019: sale solo del enlace a Wowhead de la página "Shoot"; la página de Wowhead no se ha abierto. Sin confirmar en Forever, igual que el prefijo `!`.
- Decisión de diseño (mía): va como primer candidato de "Libre 6" con la condición de enemigo vivo, delante del beneficio o la piedra que ya había, porque los seis huecos estaban ocupados y esos hechizos no se lanzan con un enemigo seleccionado.
- Ninguna de las páginas de macros de sacerdote o mago de la wiki trae una macro de varita.

## 3. Lo que las guías hacen y TiboRoleBind no

- **Variantes con modificador dentro de la macro** (`[mod:ctrl]`): TiboRoleBind usa capas de tecla, no modificadores dentro de una macro.
- **Cancelar un escudo con una segunda pulsación** (`/cancelaura Ice Block`, Divine Shield): descartado a propósito, porque machacar el botón de pánico cancelaría la inmunidad. Las guías de Forever lo ponen en Ctrl por lo mismo.
- **Cold Blood con Eviscerate, Presence of Mind con Pyroblast, Nature's Swiftness con una cura**: se pueden juntar, pero gastarían una reutilización larga en cada pulsación del rol. Se dejan separados; quien lo quiera, lo escribe en la macro del rol.
- **Shred y después Claw en una tecla**: ninguna guía lo hace, y con poca energía saldría Claw en vez de esperar a Shred.
- **`/castsequence`** para DoTs o tótems: la wiki avisa de que se atasca si un paso falla; solo se aconseja para subir de nivel.
- **`/focus` automático, `/equipslot`, `/use` de piedras y gemas, venenos**: necesitan nombres de objeto o más líneas de las que caben.
- **Call of the Elements** (un botón para los cuatro tótems): los IDs solo vienen de method.gg y no están en las tablas.
- **Pet Seduction, Sacrifice, Devour Magic**: sin ID verificado.

## 4. Avisos de las guías que afectan a lo generado

- `/stopcasting` corta tu lanzamiento aunque el hechizo esté en reutilización, y dentro del primer segundo y medio de un lanzamiento la pulsación solo cancela. Por eso no va en ningún `builder`.
- `/targetenemy [noharm][dead]` coge el enemigo más cercano, que en grupo puede no ser el correcto.
- `/petattack` en cada hechizo manda la mascota a lo que tengas seleccionado.
- La variante sobre el cursor comprueba que el enemigo esté vivo y sea hostil, no la distancia: con el cursor sobre un enemigo fuera de alcance no pasa al objetivo.
- `/cancelform` quita la forma en cada pulsación aunque el hechizo falle.
- Las habilidades de mascota no hacen nada con el demonio equivocado.

## 5. Comprobar en el juego

- Que dos `/cast` seguidos se comportan como dicen las guías: Riposte y Sinister Strike en el pícaro.
- Guerrero: `interrupt` desde actitud de batalla sin escudo cambia a rabiosa y a la segunda lanza Pummel; `opener` hace Charge fuera de combate e Intercept dentro.
- Druida: una cura desde forma de oso o felino sale de la forma y cura; en oso, el botón de pánico no la quita.
- Paladín: el builder lanza Judgement y Holy Strike en la misma pulsación.
- Brujo con el Felhunter fuera: el rol `interrupt` muestra Spell Lock. El ID (19244) es el de Classic.
- Que `[nochanneling:…]` y `!` funcionan con nombres en el idioma del cliente.
