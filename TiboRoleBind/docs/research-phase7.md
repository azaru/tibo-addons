# TiboRoleBind — Fase 7: conciencia de especialización y huecos conocidos

Fecha: 2026-11-25. Continúa [research-phase6.md](research-phase6.md). Nada de esto se ha probado dentro del juego ni se ha tocado código.

## 0. Método y límites

- Wowhead e Icy Veins devuelven 403 y no se intentó esquivarlo. Fuentes usadas: [method.gg, hechizos por clase](https://www.method.gg/wow-forever/all-class-spells/mage) (una página por clase, mismo patrón que en la fase 4), las guías de Forever de [Warcraft Tavern](https://www.warcrafttavern.com/forever/guides/) (una por especialización), los artículos de Blizzard ("Class Deep Dives") y warcraft.wiki.gg.
- Todas las páginas se leyeron a través de una herramienta que las resume; no se vio el HTML. Un ID cuenta como "verificado" solo si una página abierta en esta fase lo muestra. Las etiquetas de talento de Method se deducen de la maquetación del texto y pueden estar desplazadas una fila (la propia herramienta lo avisó en varias páginas).
- **Rango.** Los enlaces de las guías de Tavern llevan casi siempre el ID del rango más alto (Fireball 8401, Scorch 8444, Seal of Fury 20163, Penance 1240721, Spell Lock 19647...). La tabla del addon guarda el rango 1. En las tablas de abajo, la columna "debería ser" lleva el ID de rango 1 de Method ("New") cuando existe; el de Tavern se cita como otro rango del mismo hechizo. Donde solo hay un ID de Tavern se escribe "rango no indicado".
- **forever.warcraftdb.com** (la base de datos a la que enlaza Tavern) se abrió una vez (`/data/spell/19244`): la página carga los datos por JavaScript y solo devuelve plantillas vacías. Callejón sin salida; no se usó.
- **Orden de los árboles (índice 1/2/3): inferido.** Ninguna fuente lo da como "orden de la ventana de talentos". Todas las listas ([Tavern, clases](https://www.warcrafttavern.com/forever/guides/classes/), [Blizzard, Hunter y Druid](https://worldofwarcraft.blizzard.com/news/24301515)) coinciden con el orden clásico, que aquí se usa: Druida Balance/Feral/Restauración · Cazador Bestias/Puntería/Supervivencia · Mago Arcano/Fuego/Escarcha · Paladín Sagrado/Protección/Reprensión · Sacerdote Disciplina/Sagrado/Sombras · Pícaro Asesinato/Combate/Sutileza · Chamán Elemental/Mejora/Restauración · Brujo Aflicción/Demonología/Destrucción · Guerrero Armas/Furia/Protección. **[TODO]** en el juego: `/dump GetTalentTabInfo(1)`, `(2)`, `(3)` con cada clase.

## PARTE A — Especialización

### A.0 Qué clases no necesitan condiciones de especialización

- **Pícaro**: los constructores ya los decide el talento (`MUTILATE`, `HEMORRHAGE`) y el resto de la tabla vale para los tres árboles. Solo hay un caso de arma/posición (A.3).
- **Guerrero**: `MORTAL_STRIKE`, `BLOODTHIRST` y `SHIELD_SLAM` son talentos y ya colocan el constructor de Armas, Furia y Protección. Solo queda un hueco sin tecla en Protección (A.2).
- **Chamán**: el constructor ya se resuelve solo (Stormstrike es talento de Mejora; sin él, Lightning Bolt, que es lo que usa Elemental). Falta Lava Burst (A.2).
- **Sacerdote**: ninguna condición por árbol. Sombras usa Mind Flay, que es talento. Una nota de estado, no de árbol, en A.3.
- **Brujo, Cazador, Druida**: ninguna condición por árbol; sí casos de construcción o posición en A.2 y A.3.

Para comprobar "qué usa cada especialización" se ha usado esta regla: solo cuenta como fallo si el hechizo que la guía de Forever pone en el centro de la rotación no tiene ninguna tecla, o si la tabla resuelve otro hechizo del mismo rol.

### A.1 Necesitan saber el árbol (los hechizos decisores son de base)

El hechizo correcto lo conocen todos los árboles, así que "el primero conocido gana" no sirve y hace falta una condición por árbol (o por el talento que la delata).

| Clase | Árbol (índice, inferido) | Rol | La tabla resuelve ahora | Lo que dicen las guías de Forever | Hechizo e ID (rango 1) | Fuente |
|---|---|---|---|---|---|---|
| Mago | Fuego (2) | `builder` | Frostbolt 116 (primero de `{FROSTBOLT, FIREBALL}`). Fireball solo sale en `opener` si no se conoce Pyroblast; un mago de Fuego conoce Pyroblast, así que **Fireball no tiene tecla** | Rotación normal: Fireball de relleno, Scorch hasta 5 cargas de Improved Scorch, Fire Blast en cuanto esté, Pyroblast con 3 cargas de Heating Up. Variante: Frostfire Bolt como hechizo principal | **Fireball 133** (verificado, Method, nivel 1; Tavern cita 8401 = rango 7). Alternativa de variante: Frostfire Bolt 401502 (verificado, Method, nivel 40). Scorch 2948 ya está en `extra_1` cuando no se conoce Arcane Blast | [Tavern, mago de Fuego](https://www.warcrafttavern.com/forever/guides/fire-mage/), [Method, hechizos del mago](https://www.method.gg/wow-forever/all-class-spells/mage) |
| Paladín | Protección (2) | `maintain_buff` | Seal of Righteousness (21084 / 20154); Seal of Command solo para Reprensión | El sello del tanque es **Seal of Fury**, de base desde el nivel 10, no talento; su Judgement provoca a 10 yardas | **Seal of Fury 1311649** (verificado, Method, rango 1, nivel 10, no talento; 1311656 = rango 2; 20163 = rango 3, el que cita Tavern) | [Blizzard, Paladín](https://worldofwarcraft.blizzard.com/news/24302099), [Method, paladín](https://www.method.gg/wow-forever/all-class-spells/paladin), [Tavern, Protección](https://www.warcrafttavern.com/forever/guides/protection-paladin/) |

Notas:

- Mago, Arcano (1): sale mejor en A.2 (se arregla sin árbol). Escarcha (3): `FROSTBOLT` es correcto; Ice Lance ya está en `extra_2`.
- Paladín, Sagrado (1): **dudoso**. Blizzard dice que "no se asigna un sello concreto" a Sagrado; [Tavern, Sagrado](https://www.warcrafttavern.com/forever/guides/holy-paladin/) solo nombra Seal of Wisdom (20166) y Seal of Light (20165) como el debuff de Judgement, sin prescribirlos. No se propone cambio.
- Si se añade Seal of Fury delante de Righteousness **sin** condición de árbol, todos los paladines lo llevarían (es de base): hace falta la condición. Sin talento delator, el árbol es la única señal.

### A.2 Se arreglan añadiendo un hechizo que ya es (o sería) `talent = true`

No hace falta lógica de especialización: el candidato desconocido se salta solo.

| Clase | Árbol (índice, inferido) | Rol | La tabla resuelve ahora | Lo que dicen las guías | Hechizo e ID | Fuente |
|---|---|---|---|---|---|---|
| Mago | Arcano (1) | `builder` | Frostbolt 116 | Arcane Blast es "el hechizo central" de la rotación; Fireball/Frostbolt solo para pescar Missile Barrage. Arcane Blast es talento (11 puntos) | **Arcane Blast 400574** (verificado, Method, rango 1, nivel 20, talento; ya está en la tabla, solo en `extra_1`). Poner `ARCANE_BLAST` primero en `builder`. Tavern cita 1239696 (rango 2) | [Tavern, Arcano](https://www.warcrafttavern.com/forever/guides/arcane-mage/), [Blizzard, Mago y Chamán](https://worldofwarcraft.blizzard.com/news/24302097) |
| Brujo | Aflicción (1), build Wrack | `builder` | Shadow Bolt 686 (Incinerate 412758 si es de Destrucción) | Shadow Bolt "solo mientras Shadow Trance lo hace instantáneo"; el relleno es Wrack, un talento de 31 puntos de Aflicción | **Wrack 1316697** (verificado, Method, nivel 40, talento; ya en la tabla, solo en `extra_4`). Habría que ponerlo antes de `SHADOW_BOLT` en `builder` | [Tavern, Aflicción](https://www.warcrafttavern.com/forever/guides/affliction-warlock/), [Method, brujo](https://www.method.gg/wow-forever/all-class-spells/warlock) |
| Chamán | Elemental (1) | falta el hechizo | Lightning Bolt (correcto como relleno); **Lava Burst no está en la tabla** | Lava Burst es el hechizo que define la especialización: se lanza en cuanto está disponible, tras Flame Shock | **Lava Burst 408490** (visto solo en el enlace de la guía de Tavern; rango no indicado; no aparece en la página de Method). Habría que añadirlo `talent = true` (Blizzard: talento de 31 puntos de Elemental) y darle rol, p. ej. `builder` delante de `LIGHTNING_BOLT` | [Tavern, Elemental](https://www.warcrafttavern.com/forever/guides/elemental-shaman/), [Blizzard, Mago y Chamán](https://worldofwarcraft.blizzard.com/news/24302097) |
| Guerrero | Protección (3) | `aoe` | Whirlwind (solo en Berserker) o, en cualquier actitud, Cleave 845. **Thunder Clap 6343 queda sin tecla** (Cleave está siempre antes) | Mantener Thunder Clap y Demoralizing Shout siempre puestos. Blizzard: Thunder Clap se puede usar en actitud defensiva y tiene 6 s de reutilización | **Thunder Clap 6343** (verificado, Method, rango 1, nivel 6, no talento; ya en la tabla). Se arregla con `form = DEFENSIVE_STANCE` y no con el árbol. **Dudoso**: la guía lo menciona como mantenimiento, no como relleno | [Tavern, Protección](https://www.warcrafttavern.com/forever/guides/protection-warrior/), [Blizzard, Sacerdote y Guerrero](https://worldofwarcraft.blizzard.com/news/24301514) |

### A.3 Dependen de la construcción, del arma, de la posición o del estado (el índice de árbol no los resuelve)

| Clase | Caso | Qué pasa | Fuente |
|---|---|---|---|
| Brujo, Demonología (2) | Construcción de Fuego frente a Sombras | Fuego: Searing Pain (5676 rango 1; Tavern cita 17923), Immolate, Soul Fire (6353 rango 1, talento en Method). Sombras: Shadow Bolt de relleno. La tabla da `INCINERATE` > `SHADOW_BOLT`; ninguna construcción de Demonología usa Incinerate | [Tavern, Demonología](https://www.warcrafttavern.com/forever/guides/demonology-warlock/) |
| Pícaro, Combate (2) | Daga frente a otra arma | Constructor: Sinister Strike; "las construcciones con daga usan Backstab". En la tabla Sinister Strike va antes que Backstab, y Backstab necesita estar a la espalda | [Tavern, Combate](https://www.warcrafttavern.com/forever/guides/combat-rogue/) |
| Pícaro, Sutileza (3) | Hemorrhage frente a Backstab | Construcción de sangrado: Hemorrhage (talento, ya primero). Construcción de emboscada: Backstab para activar Cutthroat y Hemorrhage solo si no se llega a la espalda | [Tavern, Sutileza](https://www.warcrafttavern.com/forever/guides/subtlety-rogue/) |
| Pícaro, Asesinato (1) | `dot` | La guía dice que no se usa Rupture ("you won't bother with Rupture"); la tabla resuelve Rupture en `dot`. Hay que tener dos dagas para Mutilate | [Tavern, Asesinato](https://www.warcrafttavern.com/forever/guides/assassination-rogue/), [Blizzard vía Tavern, Pícaro y Brujo](https://www.warcrafttavern.com/forever/news/poison-pets-rogue-warlock-deep-dive-for-wow-forever/) |
| Druida, Feral (2), forma de gato | `builder` | Tabla: Claw 1082. La guía usa **Shred 5221** (rango 1, nivel 20, Method) como constructor y Claw "si no puedes ponerte a la espalda". Es un caso de posición, no de árbol; Shred ya está en `extra_1` | [Tavern, Feral](https://www.warcrafttavern.com/forever/guides/feral-druid/), [Method, druida](https://www.method.gg/wow-forever/all-class-spells/druid) |
| Druida, Balance (1) | `builder` | Tabla: Wrath 5176. La guía: "2 Starfire por 1 Wrath", Starfire es el relleno principal. **No es fallo**: Starfire (2912, rango 1, nivel 20, Method) ya está en `finisher` en forma de lanzador | [Tavern, Balance](https://www.warcrafttavern.com/forever/guides/balance-druid/) |
| Cazador, Supervivencia (3) | Raptor Strike sin tecla | La guía lo usa al entrar en cuerpo a cuerpo. `builder` = `{ARCANE_SHOT, RAPTOR_STRIKE}`, y Arcane Shot siempre se conoce, así que **Raptor Strike 2973** (verificado, Method, rango 1, nivel 1) nunca se resuelve. Mongoose Bite (1495, nivel 16) sí sale en `extra_1`, porque Sniper Shot es talento de Puntería | [Tavern, Supervivencia](https://www.warcrafttavern.com/forever/guides/survival-hunter/), [Method, cazador](https://www.method.gg/wow-forever/all-class-spells/hunter) |
| Sacerdote, Sombras (3) | Estado, no árbol | En Shadowform no se pueden lanzar curas ([Tavern, Sombras](https://www.warcrafttavern.com/forever/guides/shadow-priest/); Blizzard: "todos los hechizos que no curan" se pueden lanzar). `panic` (la caída a Flash Heal) y `self_heal_ooc` (Heal/Lesser Heal) fallarán en esa forma. Hace falta una condición de forma (`[nostance]`/cancelar la forma), no de árbol | [Blizzard, Sacerdote y Guerrero](https://worldofwarcraft.blizzard.com/news/24301514) |

Otros hechos sin consecuencia en la tabla:

- Cazador, los tres árboles: **ninguna condición por árbol**. Las guías de los tres (Bestias, Puntería, Supervivencia) usan Serpent Sting, Arcane Shot y Aimed Shot; Aimed Shot es de base para todos desde el nivel 20 ([Blizzard, Hunter y Druid](https://worldofwarcraft.blizzard.com/news/24301515); Method 19434 nivel 20, no talento).
- Sacerdote, Disciplina y Sagrado: las guías ([Disciplina](https://www.warcrafttavern.com/forever/guides/discipline-priest/), [Sagrado](https://www.warcrafttavern.com/forever/guides/holy-priest/)) dicen que no hay rotación de daño; `builder` = Smite (585) es indiferente.
- Devouring Plague y Shadow Word: Death son de base para **todos** los sacerdotes (Blizzard, niveles 20 y 32), no solo Sombras; los dos están en los huecos libres de cualquier sacerdote.

## PARTE B — Huecos conocidos

Leyenda: **verificado** = una página abierta en esta fase muestra el ID. **sin verificar** = no se vio.

### B.1 Racial de no muertos y razas Skyborne

| Elemento | ID | Estado | Fuente / qué se probó |
|---|---|---|---|
| Cannibalize | **20577** | verificado | [wiki, Cannibalize](https://warcraft.wiki.gg/wiki/Cannibalize) (enlace `wowhead.com/forever/spell=20577`) y [Tavern, racial de no muertos](https://www.warcrafttavern.com/forever/guides/undead_racials/). Forever: recupera vida **y maná** (7 % por segundo, hasta 10 s); solo cadáveres de humanoide o no muerto |
| Will of the Forsaken | 7744 | verificado (ya en la tabla) | Tavern, la misma página |
| Touch of the Grave (pasiva nueva) | 1260189 | verificado en una fuente (Tavern), pasiva: no lleva tecla | Tavern |
| Walk On Air (ambos bandos, activa, 10 s planeando) | **1259416** | verificado en una fuente (Method) | [Method, razas nuevas](https://www.method.gg/wow-forever/all-new-racial-abilities-in-world-of-warcraft-forever) |
| Read Ley Line (solo Alianza, activa) | **1259705** | verificado en una fuente (Method) | Method, igual |
| Skysight (solo Horda, activa, velocidad de movimiento) | **1259686** | verificado en una fuente (Method) | Method, igual |
| Wind Blessed (pasiva) / Elemental Insight (pasiva) | 1259710 / 1259707 | verificado en una fuente (Method); pasivas, sin tecla | Method |

Conflicto: [la wiki](https://warcraft.wiki.gg/wiki/Skyborne_(playable)) da los mismos cuatro nombres (Read Leyline, Skysight, Walk on Air, Wind Blessed, Elemental Insight) pero **sin IDs** y con cifras distintas: Skysight +10 % (Method: +15 %), Wind Blessed +1 % de celeridad (Method: 3 % Alianza, 2 % Horda), Read Leyline +100 % de regeneración (Method: 50 %). Los nombres coinciden; los números son de la beta y cambian. Los IDs de Method no se contrastaron con una segunda fuente. Qué rol sirven (utilidad para Walk On Air; movilidad para Skysight; Read Ley Line, `self_heal_ooc`) sigue siendo decisión de diseño.

### B.2 Ataques a distancia de guerrero y pícaro

| Hechizo | ID | Estado | Qué se probó |
|---|---|---|---|
| Auto Shot (cazador) | 75 | verificado | [Method, cazador](https://www.method.gg/wow-forever/all-class-spells/hunter), nivel 1 |
| Shoot Crossbow | 7919 | **solo ID de Classic** | [wiki](https://warcraft.wiki.gg/wiki/Shoot_Crossbow): enlace a `wowhead.com/classic/spell=7919`; la página dice que "permanece en Classic y Forever". No hay enlace de Forever |
| Shoot Bow, Shoot Gun | — | sin verificar | En [la wiki, Weapon](https://warcraft.wiki.gg/wiki/Weapon) son enlaces rojos (páginas inexistentes) |
| Throw (pícaro) | — | sin verificar | La [wiki, Throw](https://warcraft.wiki.gg/wiki/Throw) enlaza 121733, pero es de la versión actual, no de Forever: no vale. Las páginas [Rogue abilities (Forever)](https://warcraft.wiki.gg/wiki/Rogue_abilities_(Forever)) y [Warrior abilities (Forever)](https://warcraft.wiki.gg/wiki/Warrior_abilities_(Forever)) no listan ningún ataque a distancia; la página de Method del cazador y las del pícaro y guerrero tampoco |
| Throw (guerrero) | — | sin verificar | La wiki dice que desde 6.0.2 los guerreros no pueden usarlo; nada específico de Forever |

Resultado: no hay ID de Forever para ningún ataque a distancia de guerrero o pícaro. [Tavern, Cazador](https://www.warcrafttavern.com/forever/guides/hunter/) confirma que los cazadores usan arcos, ballestas, armas de fuego y arrojadizas, sin IDs.

### B.3 Habilidades de mascota

Solo hay una fuente de Forever con IDs: [Tavern, familias de mascotas](https://www.warcrafttavern.com/forever/guides/hunter-pet-families/) (de pruebas en la beta). No dice cuáles son manuales; solo marca las que "no se lanzan solas como debieran" y dos condiciones de lanzamiento automático. Lo que sigue es lo que dice y, aparte, mi criterio.

| Hechizo de mascota | ID (rango no indicado salvo nota) | Lo que dice la fuente |
|---|---|---|
| Bite / Claw | 17261 / 3009 | Ataques básicos; cada familia tiene uno o ambos |
| Dash / Dive | 23110 / 23148 | Cada familia tiene uno de los dos |
| Cower | 16697 | Habilidad secundaria compartida |
| Growl | 2649 es el rango 1 de Classic ([wiki, Growl](https://warcraft.wiki.gg/wiki/Growl_(pet_ability))); sin enlace de Forever | La wiki: en Classic el jugador conmuta el lanzamiento automático a mano |
| Prowl (gato) | 24455 | Especial de la familia |
| Cada especial por familia | Sonic Blast 1264482, Swipe 1264502 (solo con varios objetivos), Mine! 1265058, Charge 27685 (solo en modo Asistir y tras atacar tú), Demoralizing Screech 24579, Lava Breath 444681, Pinch 1264742*, Dismember 1264933*, Trickster's Dance 1310612*, Thunderstomp 1264455, Tendon Rip 1265042*, Savage Rend 1265069*, Scorpid Poison 24587, Web 1265883*, Dust Cloud 1265904*, Shell Shield 26064*, Lightning Breath 25012, Furious Howl 24597 | * = el autor del artículo vio que no se lanzan solos en la beta |

Mi criterio (no sale de ninguna fuente): lo que se pulsa a mano en una mascota de cazador sería Growl o Cower (según rol), Dash/Dive, Prowl y los especiales que la fuente marca con asterisco. Intimidation, Mend Pet (136, ya en la tabla) y Bestial Wrath son del jugador, no de la mascota. Kill Command no aparece en [Method, cazador](https://www.method.gg/wow-forever/all-class-spells/hunter) ni en ninguna otra página abierta: **sin verificar**.

Brujo (no hay página de Method con mascotas; las guías de Tavern para [Aflicción](https://www.warcrafttavern.com/forever/guides/affliction-warlock/) y [Demonología](https://www.warcrafttavern.com/forever/guides/demonology-warlock/) enlazan estos IDs, sin rango):

| Hechizo | ID | Estado | Nota |
|---|---|---|---|
| Spell Lock (Felhunter) | 19244 = rango 1 de Classic (la tabla lo usa); 19647 = rango 2 de Classic y el que cita Tavern | **Classic**, no visto en Forever | [wiki, Spell Lock](https://warcraft.wiki.gg/wiki/Spell_Lock) no documenta versión de Forever. [Blizzard, Pícaro y Brujo](https://www.warcrafttavern.com/forever/news/poison-pets-rogue-warlock-deep-dive-for-wow-forever/): existe y "Improved Felhunter" baja su reutilización 2 s. Tavern: "corta a los lanzadores" y Felhunter para PvP o lanzadores peligrosos |
| Devour Magic (Felhunter) | 19736 | verificado en una fuente (Tavern), rango no indicado | Disipa un beneficio |
| Sacrifice (Voidwalker) | 19443 | verificado en una fuente (Tavern) | Escudo de emergencia |
| Seduction (Sayaad) | 6358 | verificado en una fuente (Tavern) | Control de humanoides; el Sayaad sustituye al súcubo según una fuente |
| Firebolt (Imp), Torment (Voidwalker) | — | sin verificar | La [wiki, Warlock abilities (Forever)](https://warcraft.wiki.gg/wiki/Warlock_abilities_(Forever)) enlaza `Firebolt#Forever` sin ID; el resto sin ancla de Forever. Spell Lock, Devour Magic y Seduction apuntan allí a `#Classic` |

Candidatos que valdrían una tecla, según las guías: **Spell Lock** (ya en `interrupt`) y, según el caso, **Devour Magic**, **Seduction**, **Sacrifice**. Firebolt y Torment se lanzan solos por defecto en Classic (conocimiento general, sin fuente de Forever).

### B.4 Los "TODO (… no listado)" de los ficheros de clase

| Hechizo | ID | Estado | Fuente y notas |
|---|---|---|---|
| Mutilate | **399956** (rango 1, nivel 40, talento) | verificado, **pero con conflicto** | [Method, pícaro](https://www.method.gg/wow-forever/all-class-spells/rogue). Method da 1241582 como rango 2 (nivel 50). [Tavern, Asesinato](https://www.warcrafttavern.com/forever/guides/assassination-rogue/) enlaza **1310707**, sin rango. La fase 5 habló de un segundo ID, 1241584, que no se ha vuelto a ver. Sin resolver |
| Death Mark | **1316709** (rango 1, nivel 40, talento) | verificado (Method; otros rangos 1325756, 1325757, 1325758) | Misma página de Method. La [wiki](https://warcraft.wiki.gg/wiki/Rogue_abilities_(Forever)) lo coloca en Sutileza, fila 7. Tavern (Sutileza) lo usa pero sin ID |
| Missile Barrage | 400588 | visto, pero **no es un hechizo que se lance** | Es un proceso: Blizzard ([Mago y Chamán](https://worldofwarcraft.blizzard.com/news/24302097)) lo describe como talento de Arcano (16 puntos) que acelera la siguiente Arcane Missiles. El ID sale de [Tavern, Fuego](https://www.warcrafttavern.com/forever/guides/fire-mage/). No sale en la página de Method. No lleva tecla |
| Impale | — | sin verificar | La [wiki, Warrior abilities (Forever)](https://warcraft.wiki.gg/wiki/Warrior_abilities_(Forever)) lo lista como talento de Armas de 2 rangos que requiere Deep Wounds; enlaza al artículo de Classic. Es pasivo (no hay tecla); ningún ID visto. Method (guerrero) no lo lista |
| Seal of Fury | **1311649** (rango 1) | verificado | Ver A.1. Es de base (nivel 10), no talento |
| Seal of Wisdom | **20166** (rango 1, nivel 38) | verificado (ya en la tabla) | [Method, paladín](https://www.method.gg/wow-forever/all-class-spells/paladin); 20356 y 20357 son los rangos 2 y 3 |
| Trueshot Aura | **1299346** (rango 1, nivel 25, talento) | **resuelto** | [Method, cazador](https://www.method.gg/wow-forever/all-class-spells/hunter): 1299346 = rango 1, 1299348 = rango 2, **19506 = rango 3** (nivel 40; el que da Tavern), 20905 y 20906 = rangos 4 y 5. [Blizzard, Hunter y Druid](https://worldofwarcraft.blizzard.com/news/24301515) confirma "nuevos rangos inferiores" y que el talento sube a la fila 4. No es un conflicto: son rangos |
| Intimidation | 19577 (rango 1, nivel 30, talento) | ID verificado; **descripción en conflicto** | Blizzard ([Hunter y Druid](https://worldofwarcraft.blizzard.com/news/24301515)): la mascota hace un golpe crítico seguro en su siguiente ataque, requiere Bestial Swiftness; **no menciona aturdimiento**. La [guía de Bestias de Tavern](https://www.warcrafttavern.com/forever/guides/beast-mastery-hunter/) dice "golpe crítico y aturde al objetivo"; la [guía general de cazador de Tavern](https://www.warcrafttavern.com/forever/guides/hunter/) dice solo crítico. Dos de tres fuentes (y la página de Wowhead que ya se leyó en la fase 5) dicen solo crítico; la tabla lo tiene en `stun_main` |
| Feedback | **13896** (rango 1, nivel 20) | verificado | [Method, sacerdote](https://www.method.gg/wow-forever/all-class-spells/priest), marcado "recompensa de misión de la Alianza"; 19271, 19273, 19274, 19275 = rangos 2 a 5. El 6347 de la página de Wowhead no ha vuelto a salir: sin resolver |
| Shadow Word: Death | **1309595** (rango 1, nivel 32) | verificado, mismo origen que antes | Method; 1309633, 1309635, 1309636 = rangos 2 a 4. Blizzard: de base para todos los sacerdotes |
| Penance | **402174** (rango 1) | verificado (ya en la tabla) | Method; Blizzard: talento de 21 puntos de Disciplina. 1240721 (Tavern) = rango 3 |
| Prayer of Mending | **401859** (rango 1, nivel 40) | verificado, mismo origen | Method; 1240826, 1240827 = rangos 2 y 3 (Tavern, Sagrado, cita 1240827) |
| Chastise, Divine Grace, Dark Sacrifice, Confounding Flash, Contingency Plan | 1277331, 1277370, 1277324, 1277455, 1277462 | verificados con la misma fuente que antes (Method), solo reconfirmados | Method, sacerdote; los tres primeros son racial de la Alianza o de la Horda según la columna de la página |
| Summon Warhorse / Charger | 13819 / 1279399 y 23214 / 1296534 | verificados (Alianza / Horda) | [Method, paladín](https://www.method.gg/wow-forever/all-class-spells/paladin) |
| Swift Judgement, Templar's Bulwark, Oath of Light, Light's Vigil | 1310994, 1311015, 1328548, 1310911 | verificados (Method), todos talento | Method, paladín. Swift Judgement: talento de 16 puntos de Protección según Blizzard |
| Lacerate | 1328617 (rango 1) | **conflicto de naturaleza** | Method lo marca como talento y con nivel 25; [Blizzard, Hunter y Druid](https://worldofwarcraft.blizzard.com/news/24301515) dice "nueva habilidad de base, nivel 42". La tabla lo tiene como `talent = true`: si es de base, funciona igual; solo cambia desde qué nivel está disponible |
| Seal of Command | 20375 (rango 1, nivel 20) | **naturaleza sin confirmar en una página abierta** | Method marca el rango 1 como "no talento" y los rangos 2 a 5 como talento. Lo único que sostiene `talent = true` es un resumen de búsqueda (una guía de nivelación de Mobalytics: "en el nivel 20, el punto de talento va a Seal of Command") y el comentario de Icy Veins "salvo que lo tengas de talento"; no se abrió ninguna de las dos páginas. Si fuese de base, `maintain_buff` lo elegiría para los tres árboles. **[TODO]** comprobarlo en el juego con un paladín no Reprensión de nivel 20 o más |

### B.5 Lo que no se pudo verificar (resumen)

Shoot Bow, Shoot Gun, Throw (pícaro y guerrero); ningún ID de ataque a distancia de Forever para guerrero o pícaro; Impale; Kill Command; Firebolt y Torment; el rango y el ID de Spell Lock y Devour Magic en Forever; el valor 6347 de Feedback; el segundo ID de Mutilate (1241584) y el ID 1310707; Lava Burst en una segunda fuente; el orden real de los árboles; qué habilidades de mascota se pulsan a mano en Forever. Wowhead y Icy Veins no se usaron.

## Enlaces

- Method: [mago](https://www.method.gg/wow-forever/all-class-spells/mage), [pícaro](https://www.method.gg/wow-forever/all-class-spells/rogue), [paladín](https://www.method.gg/wow-forever/all-class-spells/paladin), [druida](https://www.method.gg/wow-forever/all-class-spells/druid), [chamán](https://www.method.gg/wow-forever/all-class-spells/shaman), [cazador](https://www.method.gg/wow-forever/all-class-spells/hunter), [sacerdote](https://www.method.gg/wow-forever/all-class-spells/priest), [guerrero](https://www.method.gg/wow-forever/all-class-spells/warrior), [brujo](https://www.method.gg/wow-forever/all-class-spells/warlock).
- Blizzard: [Hunter y Druid](https://worldofwarcraft.blizzard.com/news/24301515), [Sacerdote y Guerrero](https://worldofwarcraft.blizzard.com/news/24301514), [Mago y Chamán](https://worldofwarcraft.blizzard.com/news/24302097), [Paladín](https://worldofwarcraft.blizzard.com/news/24302099); el de Pícaro y Brujo se leyó a través de [Tavern](https://www.warcrafttavern.com/forever/news/poison-pets-rogue-warlock-deep-dive-for-wow-forever/).
- Tavern, guías de las 27 especializaciones: [índice](https://www.warcrafttavern.com/forever/guides/).
