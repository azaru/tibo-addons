# TiboRoleBind — Fase 5: ergonomía, habilidades sin rol y huecos libres

Fecha: 2026-11-25. Continúa [research-phase4.md](research-phase4.md).

Método: cuatro búsquedas en paralelo (una de ergonomía y del ratón, tres de habilidades por clase). Wowhead e Icy Veins devolvieron 403 a las consultas automáticas y no se usaron. Las páginas se leyeron a través de una herramienta que resume, así que las citas son paráfrasis salvo el manual de Logitech, leído como imagen. "Sin verificar para Forever" significa que la fuente solo describe la versión de Classic.

## 1. Ergonomía

### Lo que dicen las fuentes

| Tema | Qué dicen | Fuente |
|---|---|---|
| Teclas de primer nivel | 1–4, R, F, C, Q/E, botones 4 y 5 del ratón, rueda | [Skill Capped](https://www.skill-capped.com/wowarticles/general/keybindings-guide/), [guía PvP](https://www.aoeah.com/news/1719--dragonflight-keybinding-guide-for-pvp-2023--how-to-set-the-best-keybinds-in-wow-dragonflight) |
| Segundo nivel | ~ (la tecla a la izquierda del 1), 5, T, G, V: "un pequeño estiramiento" | Las mismas |
| Tercer nivel | Z, X: "no funciona para la mayoría de las manos" | Guía PvP |
| Modificadores | Shift es el mejor; Ctrl y Alt, cerca. Shift sobre teclas de movimiento no es ideal para combate | Las mismas |
| Cortes y control frecuente | En teclas de primer nivel | Skill Capped |
| Defensivos | En teclas fáciles de pulsar con pánico y sin modificador; no hace falta una de primer nivel porque se pulsan poco | Skill Capped, guía PvP |
| CD ofensivos | Los cortos en segundo nivel, los de 2 minutos en tercero | Skill Capped |
| Fuera de combate | Montura, comida, bufos: combinaciones con Shift | Skill Capped |
| Coherencia | La misma función en la misma tecla en todas las clases | Hilos de foros de Blizzard (no leídos directamente) |

### Lo que no dice ninguna fuente

- Qué dedo pulsa cada tecla ni qué movimiento se pierde al pulsarla. El argumento "el 1 te quita el desplazamiento a la izquierda" es razonamiento propio; lo más cercano en las fuentes es "es difícil pulsar el 1 mientras te desplazas a la izquierda".
- Cuál de los dos botones de pulgar es más cómodo. Solo hay blogs de fabricantes que dicen que depende del agarre y del tamaño de la mano. El orden builder/finisher en el pulgar sigue siendo una elección sin respaldo.
- Si conviene poner la habilidad principal en el pulgar o en el teclado.
- Que WoW en macOS invierta la rueda con el desplazamiento natural. Sí está documentado otro fallo: en Mac las teclas de rueda sin modificador necesitan un giro grande para dispararse ([foro de Blizzard](https://us.forums.blizzard.com/en/wow/t/mouse-wheel-bugged/2096750)).

### Logitech G502 X Plus

Del manual de Logitech ([PDF](https://static.bhphoto.com/lit_files/876701.pdf), página 7) y de la [ficha técnica](https://support.logi.com/hc/en-au/articles/7639125500183-Specification-G502-X-PLUS-Wireless-RGB-Gaming-Mouse):

- G4 = atrás, G5 = adelante: son los botones 4 y 5 del sistema, sin G HUB.
- G6 = cambio de DPI, en el lado del pulgar; se puede girar 180° o quitar.
- G7 = bajar DPI, G8 = subir DPI, junto al clic izquierdo; G8 es el superior.
- G9 = cambio de perfil, detrás de la rueda, bajo el interruptor de modo de la rueda (que no es programable). Esto confirma la posición que estaba como TODO.
- G6 a G9 son funciones internas del ratón: necesitan G HUB para enviar una tecla.
- Nota posterior: G HUB usa otra numeración en su pantalla de asignaciones (visto en capturas del usuario): G5 = cambio de DPI del pulgar, G11 = bajar DPI, G10 = subir DPI, G7/G8 = inclinar rueda a izquierda/derecha. El addon usa ahora los nombres de G HUB; el número del botón de detrás de la rueda no está confirmado.

### Decisiones

- La plantilla existente coincide con los niveles de teclas de las guías y no se ha cambiado, pero hay dos puntos donde la investigación va en contra y que quedan abiertos:
  - **Clic de rueda**: una fuente dice que solo es buen sitio si la rueda no está asignada, porque al pulsarla se puede girar sin querer. La plantilla tiene `defensive_minor` en el clic con `interrupt` y `stun_main` en la rueda.
  - **Rueda en macOS**: el fallo documentado (hace falta un giro grande para que se dispare) afectaría justo a `interrupt` y `stun_main`, las dos teclas de reacción más urgentes. Con Shift funciona con normalidad, según los mismos hilos.
- Los huecos libres ocupan las mejores teclas que quedaban, por ese orden: `4` (primer nivel), `5`, `T`, `G` (segundo), `X`, `Z` (tercero).
- Cambio posterior a petición del usuario: Libre 1, que lleva la habilidad sin rol más usada de cada clase, pasa a la `F` y `utility` al `4`; builder y finisher se intercambian en el pulgar (builder detrás). En la tabla del apartado 3, la columna de Libre 1 corresponde ahora a la `F`.
- La rueda invertida pasa a ser un ajuste, porque el usuario la tiene así; no hay fuente que lo explique.

## 2. Identificadores: conflictos que no lo eran

Varios "conflictos entre fuentes" eran rangos distintos del mismo hechizo. La wiki y method.gg coinciden en cuál es el rango 1:

| Hechizo | Rango 1 | El otro ID |
|---|---|---|
| Shank (pícaro) | 1329283 | 1329549 = rango 2 |
| Slam (guerrero) | 1240193 | 1464 = rango 2 |
| Conflagrate (brujo) | 1293817 | 17962 = rango 3 |
| Arcane Blast (mago) | 400574 | 1239696, 1239697 = rangos superiores |
| Holy Shock (paladín) | 1311606 | 20473 = rango 2 (nivel 40) |

Siguen sin resolver: Trueshot Aura (19506 en la wiki, 1299346 en method.gg), el segundo ID de Mutilate (1241584), Black Arrow y el efecto de Preparation en Forever.

## 3. Huecos libres

Seis roles sin función propia (`extra_1` … `extra_6`). Cada clase los rellena por defecto con las habilidades sin rol que las guías de Forever dan como más usadas, y cada personaje puede sustituirlas en la pestaña Roles. El reparto es criterio propio a partir de las fuentes.

| Clase | Libre 1 (`4`) | Libre 2 (`5`) | Libre 3 (`T`) | Libre 4 (`G`) | Libre 5 (`X`) | Libre 6 (`Z`) |
|---|---|---|---|---|---|---|
| Pícaro | Shank | Ghostly Strike → Riposte | Death Mark | Premeditation (sigilo) → Preparation | Distract | (vacío) |
| Guerrero | Sunder Armor | Overpower | Slam | Spearing Strike | Sweeping Strikes | Revenge (defensiva) → Demoralizing Shout |
| Cazador | Sniper Shot → Mongoose Bite | Strider Kick | Summon Hawk | Immolation Trap | Tranquilizing Shot → Viper Sting | Flare → Scare Beast |
| Paladín | Holy Shock | Righteous Fury solo en Protección (Hammer of Wrath pasó al rematador, 2026-11-25) | Blessing of Protection | Blessing of Kings → Might | Holy Shield (escudo) → Holy Wrath | Divine Favor → Seal of Wisdom |
| Chamán | Windfury Weapon → Rockbiter | Water Shield | Windfury Totem → Strength of Earth | Totemic Call → Totemic Recall | Tremor Totem | Healing Stream → Mana Spring |
| Druida | felino: Shred · oso: Demoralizing Roar · resto: Faerie Fire | felino: Shifting Power · oso: Growl · resto: Thorns | felino: Rip · oso: Enrage · resto: Insect Swarm | felino: Cower · oso: Challenging Roar · resto: Innervate | Remove Curse → Abolish Poison | Hibernate → Soothe Animal |
| Mago | Arcane Blast → Scorch | Ice Lance → Arcane Missiles | Arcane Wrath → Cone of Cold | Blizzard → Flamestrike | Cold Snap → Frost Ward | Arcane Intellect |
| Brujo | Bane of Agony | Conflagrate → Searing Pain | Curse of the Elements → Weakness | Wrack → Siphon Life → Drain Soul | Bane of Havoc → Curse of Exhaustion → Tongues | Create Healthstone |
| Sacerdote | Devouring Plague | Shadow Word: Death | Vampiric Embrace | Shadowform → Penance | Renew (a ti) | Power Word: Fortitude (a ti) |

Fuentes de uso: guías de Forever de [Warcraft Tavern](https://www.warcrafttavern.com/forever/guides/) (pícaro, guerrero, cazador, paladín, chamán, druida, mago, brujo, sacerdote), [Conquest Capped](https://conquestcapped.com/guides/wow-forever/wow-forever-assassination-rogue-rotation/) y [Method](https://www.method.gg/wow-forever/wow-forever-warrior-leveling-guide-and-talents). Varias son de la beta.

Qué hacen las habilidades nuevas de Forever, según la wiki:

- **Shank**: golpe instantáneo con la mano secundaria (50 % de daño de arma), devuelve más energía de la que cuesta, no puede fallar, 10 s de reutilización. Las guías de Asesinato lo pulsan siempre que está disponible.
- **Mutilate**: golpea con las dos armas y da 2 puntos de combo; es el generador de Asesinato. Requisito de daga no indicado para Forever.
- **Death Mark**: remate con 10 s de reutilización que acumula parte del daño y lo aplica a los 6 s.
- **Spearing Strike**: golpe instantáneo con daño extra a gigantes, dragonantes y objetivos montados, a los que desmonta; 20 s.
- **Strider Kick**: patada cuerpo a cuerpo, 8 s; **no** corta lanzamientos.
- **Sniper Shot**: 4 s de lanzamiento, 15 s de reutilización; alarga el alcance de los tres disparos siguientes.
- **Summon Hawk**: halcón que ataca 18 s; comparte reutilización con Arcane Shot.
- **Seal of Fury, Templar's Bulwark, Swift Judgement, Oath of Light, Light's Vigil**: paladín, sobre todo Protección y Sagrado.
- **Rage of the Farseer**: +30 % de velocidad de ataque 25 s, 3 min.
- **Totemic Call**: trae tus tótems a tu posición.
- **Primal Bite** (oso, 6 s), **Lacerate** (oso, sangrado acumulable), **Shifting Power** (felino, convierte maná en energía, 8 s).
- **Arcane Blast / Arcane Wrath**, **Ice Lance** (+300 % a objetivos congelados), **Frostfire Bolt**.
- **Incinerate**, **Conflagrate** (necesita tu Immolate en el objetivo), **Wrack**, **Bane of Havoc**, **Curse of the Elements**.
- **Shadow Word: Death** (daña al sacerdote si el objetivo sobrevive; las fuentes no coinciden en la reutilización ni en el daño de rebote), **Penance**, **Prayer of Mending**.

## 4. Cambios en los roles existentes

| Clase | Cambio | Motivo |
|---|---|---|
| Pícaro | `builder`: Mutilate → Hemorrhage → Sinister Strike → Backstab | Son el generador de Asesinato y de Sutileza para quien tenga el talento |
| Pícaro | `utility`: Sap en sigilo, Expose Armor fuera | Sap solo funciona en sigilo y dejaba la tecla muerta el resto del combate (petición del usuario) |
| Cazador | `stun_main`: Intimidation | La wiki lo describe como aturdimiento de 3 s de la mascota (más crítico); la página de Wowhead que se abrió en la fase 4 hablaba solo de crítico. Dos fuentes que no coinciden → [TODO] comprobar en el juego |
| Paladín | `stun_main`: Hammer of Justice (antes Repentance) | Es el aturdimiento. `interrupt` queda vacío porque no hay corte (decisión del usuario, 2026-11-25; antes repetía Hammer of Justice) |
| Paladín | `cc_long`: Repentance (antes Blessing of Protection) | Blessing of Protection es una inmunidad, no un control |
| Paladín | `cc_quick`: vacío; Cleanse y Purify pasan a `utility` | Son disipaciones |
| Paladín | `opener`: Seal of the Crusader (antes Hammer of Wrath) | Hammer of Wrath es una ejecución; las guías abren con ese sello |
| Paladín | `defensive_major`: Divine Shield → Templar's Bulwark → Divine Protection | Habilidad nueva de Protección; Divine Protection cubre hasta el nivel 34 |
| Paladín | `mount`: Charger → Warhorse (Alianza y Horda) | Monturas de clase; IDs solo de method.gg |
| Chamán | `cd_offensive`: Rage of the Farseer | El rol estaba vacío |
| Druida | `interrupt`: Feral Charge solo en oso | En felino solo salta |
| Druida | `finisher` en oso: Primal Bite; `dot` en oso: Lacerate | Antes el oso no tenía ninguno de los dos |
| Mago | `opener`: Pyroblast → Fireball | Sin el talento el rol quedaba vacío |
| Brujo | `builder`: Incinerate → Shadow Bolt | Las guías de Destrucción lo usan desde el nivel 40 |

## 5. Señalado por la investigación y no cambiado

Son observaciones razonables que no se han aplicado, con el motivo:

- *(Resuelto en parte el 2026-11-25: ver [research-phase7.md](research-phase7.md); el mago y el paladín ya distinguen la rama, y Libre 1 del mago pasa a ser Scorch.)* **El addon no conocía la rama de talentos.** El `builder` del mago sigue siendo Frostbolt aunque seas Arcano; Arcane Blast queda en Libre 1. Igual con Water Shield frente a Lightning Shield en el chamán.
- **Condiciones que no se pueden comprobar**: estar detrás del objetivo (Shred, Garrote, Pounce, Ravage), tener un tótem de fuego puesto (Fire Nova), tener tu Immolate en el objetivo (Conflagrate), objetivo congelado (Ice Lance), reactivo en las bolsas (Vanish).
- **Roles que la clase no tiene de verdad** y se cubren con lo más parecido: `interrupt` del cazador (Scatter Shot) y del paladín (Hammer of Justice); `cc_long` del chamán (Earthbind Totem); `cc_quick` del chamán (Frost Shock).
- **Asignaciones discutibles que se dejan**: Victory Rush como `self_heal_ooc` del guerrero (golpe con 30 s de reutilización), Drain Life como `self_heal_ooc` del brujo (necesita un enemigo), Fade como `defensive_minor` del sacerdote (solo reduce amenaza), Presence of Mind e Inner Focus como `cd_offensive`, Holy Strike como `builder` del paladín (10 s de reutilización), Grounding Totem como `defensive_major`.
- **Habilidades de mascota** (Spell Lock, Seduction, Sacrifice, Devour Magic): ninguna fuente da su ID de Forever. En la fase 6 se añade Spell Lock como corte del brujo, lanzado por nombre como hacen las guías y con el ID de Classic.
- **Kit de sanación**: sigue sin tratarse; el addon está orientado a daño y juego en solitario.
- **Lava Burst** del chamán aparece en guías pero no en la lista de method.gg.

## 6. Comprobar en el juego

- Que cada hueco libre lance la habilidad de la tabla en un personaje que la tenga.
- Paladín: que el rol Montura muestre el Warhorse o el Charger sin arrastrar nada.
- Pícaro con Mutilate: que el builder pase a Mutilate.
- Los IDs marcados "solo method.gg": monturas del paladín, Rage of the Farseer, Totemic Call.
