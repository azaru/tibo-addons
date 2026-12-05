# TiboRoleBind — Fase 4: investigación del resto de clases

> La [fase 5](research-phase5.md) corrige parte de este documento: varios conflictos de ID eran rangos del mismo hechizo, cambian algunos roles y se añaden los huecos libres.

Fecha: 2026-11-24. Nada de esto se ha probado dentro del juego. Leyenda de estados: la de [research-phase1.md](research-phase1.md).

## 1. Clases de Forever

Son las nueve clásicas, sin altas ni bajas: Druida, Cazador, Mago, Paladín, Sacerdote, Pícaro, Chamán, Brujo, Guerrero. [D]
Fuentes: [Blizzard, razas y clases](https://worldofwarcraft.blizzard.com/news/24304075/), [wiki WoW Forever](https://warcraft.wiki.gg/wiki/WoW_Forever).

Los identificadores de clase de las tablas (`WARRIOR`, `HUNTER`, `PRIEST`, `SHAMAN`, `MAGE`, `WARLOCK`, `DRUID`) son los que devuelve `UnitClass` como segundo valor en todas las versiones del juego para estas clases; no hay fuente específica de Forever → [TODO] `/dump UnitClass("player")` con cada clase.

## 2. Método y nivel de verificación

1. **Lista de habilidades y niveles**: páginas `<Clase> abilities (Forever)` de warcraft.wiki.gg. No traen IDs.
2. **Wowhead Forever**: se abrió `wowhead.com/forever/spell=<ID>` para cada candidato (ID de Classic como hipótesis) y se aceptó solo si la página cargaba con el nombre esperado. Las páginas no muestran el rango.
3. **Method** (`method.gg/wow-forever/all-class-spells/<clase>`): lista cada hechizo por nivel con su ID, y marca con "New" la primera vez que se aprende (rango 1) y con "Rank N" los siguientes.

Limitaciones:
- Todas las páginas se leyeron a través de una herramienta que las resume; no se vio el HTML.
- Wowhead empezó a devolver **403** a mitad de la investigación (demasiadas peticiones). Chamán y Druida quedaron a medias en Wowhead y se completaron con Method. Esos IDs están marcados `method.gg only` en los ficheros de clase.
- Para Druida y Chamán se consultó además la página de cada habilidad en warcraft.wiki.gg (55 páginas): sus enlaces `/forever/` dan el mismo ID que Method en todos los casos en que existen. No tienen enlace de Forever (solo de Classic): Frenzied Regeneration, Cure Poison, Abolish Poison, Innervate, Rebirth (Druida); Grounding Totem, Cure Poison, Cure Disease, Nature's Swiftness, Reincarnation (Chamán). De esos, **Grounding Totem** está asignado a `defensive_major` con una sola fuente (Method).
- Comprobación cruzada: Method coincide con Wowhead en todos los IDs que ambos cubren **excepto estos**, que se han dejado fuera de las tablas:

| Hechizo | Wowhead | Method |
|---|---|---|
| Slam (Guerrero) | 1464 | 1240193 |
| Conflagrate (Brujo) | 17962 | 1293817 |
| Trueshot Aura (Cazador) | 19506 | 1299346 |
| Shank (Pícaro, sin rol) | 1329549 | 1329283 |
| Holy Shock (Paladín, sin rol) | 20473 | 1311606 |
| Seal of Righteousness (Paladín) | 21084 | 20154 |
| Arcane Blast (Mago) | 1239696, 1239697, 400586 (resultados de búsqueda, sin abrir) | 400574 |

Seal of Righteousness es la excepción: como es el Sello de reserva del paladín, la tabla lleva **los dos IDs** como candidatos (dan el mismo nombre de hechizo, así que no hay riesgo). El contraste con Method se hizo para las nueve clases, incluidas Pícaro y Paladín de la fase 2; de paso resuelve varios TODO de la fase 1 con una sola fuente: Seal of Fury 1311649, Seal of Wisdom 20166, Mutilate 399956, Summon Warhorse 13819 (Alianza) / 1279399 (Horda), Summon Charger 23214 / 1296534. Venom no aparece en Method.

Esto indica que un ID de Classic puede seguir existiendo en la base de datos de Forever sin ser el que aprende el personaje. Si en el juego un rol sale vacío teniendo el hechizo, el ID es el primer sospechoso: `/dump C_SpellBook.FindSpellBookSlotForSpell(<id>, true)`.

Páginas de Wowhead abiertas con nombre correcto, por clase: Guerrero 41, Cazador 44, Sacerdote 46, Mago 35, Brujo 53 (incluye mascotas), Druida 29, Chamán 21.

## 3. IDs propios de Forever (distintos de Classic)

| Clase | Hechizo | ID | Fuente |
|---|---|---|---|
| Guerrero | Victory Rush | 402927 | Wowhead + Method |
| Guerrero | Spearing Strike (talento nuevo) | 1310222 | Method |
| Cazador | Strider Kick / Sniper Shot / Summon Hawk (talentos nuevos) | 1317257 / 1310687 / 1293241 | wiki + Method |
| Mago | Ice Lance / Frostfire Bolt | 1312002 / 401502 | Method |
| Mago | Arcane Wrath (talento nuevo) | 1326079 | wiki + Method |
| Brujo | Curse of the Elements / Incinerate / Wrack / Bane of Havoc | 440892 / 412758 / 1316697 / 1225228 | Method |
| Druida | Ferocious Bite / Feral Charge | 1328618 / 1238122 | Method |
| Druida | Lacerate / Wild Growth / Shifting Power / Primal Bite / Poised | 1328617 / 408120 / 1322605 / 407995 / 1328829 | Method |
| Chamán | Water Shield / Riptide / Fire Nova | 408510 / 408521 / 408341 | Method |
| Chamán | Call of the Elements / Ancestors / Spirits, Totemic Call | 66842 / 66843 / 66844 / 437009 | Wowhead (el primero) + Method |
| Sacerdote | Shadow Word: Death / Penance / Prayer of Mending | 1309595 / 402174 / 401859 | Method (no están en la tabla) |

Otros cambios: Curse of Agony y Curse of Doom se llaman **Bane of Agony / Bane of Doom** (mismos IDs, 980 y 603). Ice Block es 11958 en Wowhead y en Method (la wiki asigna ese ID a Cold Snap; Method da 12472 a Cold Snap).

No aparecen en ninguna lista de Forever: Tiger's Fury, Wyvern Sting, Elemental Mastery, Bloodlust/Heroism, Missile Barrage (sin ID), Impale (sin ID).

## 4. Reparto de roles propuesto

Tu tabla solo cubría Pícaro y Paladín; todo lo de abajo es **propuesta mía**. Criterio: seguir el precedente de tu tabla (el paladín pone un aturdimiento en `interrupt`), y dejar un rol vacío antes que forzar un hechizo que no encaja. "→" separa candidatos por orden (gana el primero que el personaje conozca). **Guerrero y Druida cambian de hechizo según la actitud o la forma en varios roles: sus columnas de aquí muestran solo el hechizo sin condición; el reparto completo está en el apartado 7.**

| Rol | Guerrero | Cazador | Sacerdote | Chamán | Mago | Brujo | Druida |
|---|---|---|---|---|---|---|---|
| interrupt | Shield Bash (ver 7) | Scatter Shot | Silence | Earth Shock | Counterspell | — | Feral Charge (ver 7) |
| stun_main | Concussion Blow | — | — | — | — | — | (ver 7) |
| cc_quick | Piercing Howl → Hamstring | Concussive Shot | Psychic Scream | Frost Shock | Frost Nova | Death Coil | Nature's Grasp |
| defensive_major | Shield Wall | Deterrence | PW: Shield @player | Grounding Totem | Ice Block | — | Barkskin |
| panic | Last Stand | Feign Death | Desperate Prayer → Flash Heal @player | Lesser Healing Wave @player | Ice Barrier | Howl of Terror | Regrowth @player |
| mobility | Intercept | Aspect of the Cheetah | — | Ghost Wolf | Blink | — | Travel Form → Dash |
| cc_long | Intimidating Shout | Freezing Trap | Shackle Undead | Earthbind Totem | Polymorph | Fear | Entangling Roots |
| defensive_minor | (ver 7) | Disengage | Fade | Stoneclaw Totem | Mana Shield | Shadow Ward | Rejuvenation @player |
| builder | Mortal Strike → Bloodthirst → Shield Slam → Heroic Strike | Arcane Shot → Raptor Strike | Mind Flay → Smite | Stormstrike → Lightning Bolt | Frostbolt → Fireball | Shadow Bolt | Wrath |
| finisher | Execute | Aimed Shot | Mind Blast | Chain Lightning | Fire Blast | Shadowburn | Starfire |
| maintain_buff | Battle Shout | Aspect of the Hawk → Monkey | Inner Fire | Lightning Shield | Mage → Ice → Frost Armor | Demon Armor → Demon Skin | Mark of the Wild @player |
| dot | Rend | Serpent Sting | Shadow Word: Pain | Flame Shock | — | Corruption | Moonfire |
| opener | Charge (ver 7) | Hunter's Mark | Holy Fire | Searing Totem | Pyroblast | Immolate | Cat Form |
| aoe | Cleave → Thunder Clap | Multi-Shot | Holy Nova | Magma Totem → Fire Nova | Arcane Explosion | Rain of Fire | Hurricane |
| cd_offensive | Death Wish → Recklessness | Bestial Wrath → Rapid Fire | Power Infusion → Inner Focus | — | Arcane Power → Combustion → Presence of Mind | — | — |
| utility | Bloodrage (ver 7) | Wing Clip | Dispel Magic | Purge | Remove Lesser Curse | Life Tap | Dire Bear Form → Bear Form |
| self_heal_ooc | Victory Rush | Mend Pet | Heal → Lesser Heal @player | Healing Wave @player | Evocation | Drain Life | Healing Touch @player |

Elecciones dudosas, para que las revises:
- **Mago `builder`**: Frostbolt gana siempre a Fireball desde el nivel 4 (igual que Sinister Strike/Backstab en el pícaro). Un mago de fuego: `/trb set builder spell:133`.
- **Mago `self_heal_ooc` = Evocation** y **Cazador = Mend Pet**: no son curas propias; es lo más parecido a "recuperarse fuera de combate".
- **Guerrero `self_heal_ooc` = Victory Rush**: se usa en combate, pero es su única cura.
- **Cazador `interrupt` = Scatter Shot** (talento): no tiene interrupción; mismo criterio que Hammer of Justice en el paladín.
- **Cazador `defensive_minor` = Disengage**: en Forever la página solo muestra reducción de amenaza, sin salto.
- **Druida `interrupt`**: Feral Charge (talento) interrumpe 4 s en forma de oso según la wiki; sin el talento queda Bash en oso, que solo aturde.
- **Guerrero, elegidos al añadir las actitudes**: Berserker Rage como `defensive_minor` en rabiosa, Taunt como `utility` en defensiva, Intercept como `opener` en rabiosa (además de `mobility`).
- **Druida, elegidos al añadir las formas**: Frenzied Regeneration como `panic` en oso; Claw (no Shred, que exige estar detrás) como `builder` felino; `stun_main` = Pounce en felino y Bash en oso, sin hechizo en forma de lanzador.
- **Druida `opener` = Cat Form y `utility` = (Dire) Bear Form**: las formas no encajan en ningún rol y son imprescindibles; las he puesto donde no quitaban sitio a nada.
- **Chamán `cc_long` = Earthbind Totem**: es una ralentización de área, no un control largo. `opener` = Searing Totem por descarte.
- **Brujo `panic` = Howl of Terror**, sin `defensive_major`.

## 5. Límites del modelo actual (no resueltos en esta fase)

1. **Actitudes y formas: resuelto con macros condicionales** (ver apartado 7). El sigilo de Pounce y Ravage está en el apartado 8. Queda fuera Shred, que exige estar detrás del objetivo.
2. **Habilidades de mascota** (Spell Lock, Seduction, Sacrifice del brujo; las del cazador): la comprobación "¿lo conoce?" solo mira el libro del jugador, y `/trb set` también la aplica. No se pueden asignar todavía. Por eso el brujo no tiene `interrupt`.
3. **Hechizos raciales de sacerdote** (Desperate Prayer, etc.) están en la tabla; los nuevos de Forever (Divine Grace, Dark Sacrifice…) solo tienen ID de Method y no los he incluido.
4. **Nombres con dos puntos o apóstrofo** (Power Word: Shield, Hunter's Mark, Nature's Grasp): van por nombre en `/cast` o en `SetOverrideBindingSpell`; debería funcionar, pero pruébalo.
5. **Rango 1**: si alguno de los IDs no es el de rango 1 real, un personaje de nivel bajo verá el rol vacío hasta aprender ese rango. Method marca el rango 1 de forma explícita y coincide, así que el riesgo se concentra en los talentos.

## 6. Comprobaciones en el juego añadidas

```
/dump UnitClass("player")
/dump C_SpellBook.FindSpellBookSlotForSpell(1464, true), C_SpellBook.FindSpellBookSlotForSpell(1240193, true)
/dump C_SpellBook.FindSpellBookSlotForSpell(17962, true), C_SpellBook.FindSpellBookSlotForSpell(1293817, true)
/dump C_SpellBook.FindSpellBookSlotForSpell(19506, true), C_SpellBook.FindSpellBookSlotForSpell(1299346, true)
```

Las tres últimas (con un guerrero, un brujo y un cazador que tengan el hechizo) resuelven esos tres conflictos. Lo mismo vale para Shank (1329549 / 1329283), Holy Shock (20473 / 1311606), Seal of Righteousness (21084 / 20154) y Arcane Blast (400574 y los otros tres).

## 7. Macros por actitud y forma

Un candidato de la tabla de clase puede llevar `form = <actitud o forma>`. El rol lanza entonces el primer candidato conocido de la forma actual y, si no hay ninguno, el primero sin `form`. Se aplica como una macro generada, por ejemplo `/cast [stance:3] Pummel; Shield Bash`. Si al final solo queda un hechizo, se enlaza sin condición, como antes.

| Elemento | Estado | Notas |
|---|---|---|
| `GetNumShapeshiftForms()`, `GetShapeshiftFormInfo(i)` → `icon, active, castable, spellID` | [D] | La wiki los lista para Forever 1.60.1. `GetNumShapeshiftForms` puede devolver 0 antes de que cargue la UI. |
| Evento `UPDATE_SHAPESHIFT_FORMS` (cambia el conjunto de formas) | [D] | Wiki, listado para Forever 1.60.1. TiboRoleBind reaplica al recibirlo. |
| Condicional `[stance:N]` / `[form:N]` | [D] | Wiki (cliente moderno, sin nota de versión). Dos guías de Forever lo usan: guerrero con `[stance:3] Pummel` y `[stance:2] Taunt`; druida feral con `[form:1] Bash` y `[form:3] !Prowl`. |
| N = posición en la barra de formas | [TODO] | Es lo que encaja con las guías (oso 1, acuática 2, felino 3). La wiki se contradice en el druida (otra página da felino = 2). TiboRoleBind **no usa números fijos**: busca cada forma en la barra del personaje por el ID de hechizo y usa esa posición. Si en el juego la macro lanza el hechizo de otra forma, este supuesto es el que falla. |

Si la API de formas no existe, todos los candidatos se tratan como sin condición (comportamiento anterior). Una forma que el personaje no tiene se salta.

Reparto con formas (sustituye a las columnas de Guerrero y Druida del apartado 4 en estos roles):

| Rol | Guerrero | Druida |
|---|---|---|
| interrupt | Rabiosa: Pummel · resto: Shield Bash | Feral Charge (talento, cualquier forma) → oso: Bash |
| stun_main | Concussion Blow | felino: Pounce (ver 8) · oso: Bash |
| panic | Last Stand | oso: Frenzied Regeneration · resto: Regrowth @player |
| mobility | Intercept | felino: Dash · resto: Travel Form |
| defensive_minor | Defensiva: Shield Block · Rabiosa: Berserker Rage | Rejuvenation @player |
| builder | (sin cambios) | felino: Claw · oso: Maul · resto: Wrath |
| finisher | Execute | felino: Ferocious Bite → Rip · resto: Starfire |
| dot | Rend | felino: Rake · resto: Moonfire |
| opener | Rabiosa: Intercept · resto: Charge | felino: Ravage (ver 8) · resto: Cat Form |
| aoe | Rabiosa: Whirlwind · resto: Cleave → Thunder Clap | oso: Swipe · resto: Hurricane |
| utility | Defensiva: Taunt · resto: Bloodrage | Dire Bear Form → Bear Form |

Fuentes: [Macro conditionals](https://warcraft.wiki.gg/wiki/Macro_conditionals), [GetShapeshiftFormInfo](https://warcraft.wiki.gg/wiki/API_GetShapeshiftFormInfo), [GetNumShapeshiftForms](https://warcraft.wiki.gg/wiki/API_GetNumShapeshiftForms), [GetShapeshiftForm](https://warcraft.wiki.gg/wiki/API_GetShapeshiftForm), [UPDATE_SHAPESHIFT_FORMS](https://warcraft.wiki.gg/wiki/UPDATE_SHAPESHIFT_FORMS), [macros de guerrero (RankedBoost)](https://rankedboost.com/world-of-warcraft/forever/macros/warrior/), [macros de druida feral (Skill Capped)](https://www.skill-capped.com/wowarticles/forever/guides/feral-druid-pvp-guide/macros/).

## Fuentes

- Wiki: [Warrior](https://warcraft.wiki.gg/wiki/Warrior_abilities_(Forever)), [Hunter](https://warcraft.wiki.gg/wiki/Hunter_abilities_(Forever)), [Priest](https://warcraft.wiki.gg/wiki/Priest_abilities_(Forever)), [Shaman](https://warcraft.wiki.gg/wiki/Shaman_abilities_(Forever)), [Mage](https://warcraft.wiki.gg/wiki/Mage_abilities_(Forever)), [Warlock](https://warcraft.wiki.gg/wiki/Warlock_abilities_(Forever)), [Druid](https://warcraft.wiki.gg/wiki/Druid_abilities_(Forever)), [Strider Kick](https://warcraft.wiki.gg/wiki/Strider_Kick), [Sniper Shot](https://warcraft.wiki.gg/wiki/Sniper_Shot), [Summon Hawk](https://warcraft.wiki.gg/wiki/Summon_Hawk), [Arcane Wrath](https://warcraft.wiki.gg/wiki/Arcane_Wrath), [Cold Snap](https://warcraft.wiki.gg/wiki/Cold_Snap).
- Wowhead Forever: `https://www.wowhead.com/forever/spell=<ID>` para cada ID no marcado `method.gg only`.
- Method: [rogue](https://www.method.gg/wow-forever/all-class-spells/rogue), [paladin](https://www.method.gg/wow-forever/all-class-spells/paladin), [druid](https://www.method.gg/wow-forever/all-class-spells/druid), [shaman](https://www.method.gg/wow-forever/all-class-spells/shaman), [mage](https://www.method.gg/wow-forever/all-class-spells/mage), [warlock](https://www.method.gg/wow-forever/all-class-spells/warlock), [hunter](https://www.method.gg/wow-forever/all-class-spells/hunter), [warrior](https://www.method.gg/wow-forever/all-class-spells/warrior), [priest](https://www.method.gg/wow-forever/all-class-spells/priest).
- [Deep dive de Mago y Chamán (copia en Wowhead)](https://www.wowhead.com/forever/news/mage-and-shaman-class-deep-dive-for-world-of-warcraft-forever-383305), [raciales de sacerdote (Blizzard Watch)](https://blizzardwatch.com/2026/10/09/every-priest-racial-ability-wow-forever/).

## 8. Sigilo

Añadido después de las pruebas en el juego. Un candidato puede llevar `stealth = true`; se traduce a la condición de macro `[stealth]`, sola o junto a la de forma (`[stance:3,stealth]`).

- Fuente: [Macro conditionals](https://warcraft.wiki.gg/wiki/Macro_conditionals) lista `stealth` (evalúa `IsStealthed`, "Self-explanatory"). La página no dice a qué versiones aplica ni si cubre Prowl, Vanish o Shadowmeld → [TODO] probar en el juego.
- Pícaro: `stun_main` = Cheap Shot en sigilo, Kidney Shot fuera; `dot` = Garrote en sigilo, Rupture fuera; `opener` = en sigilo Ambush con daga y Cheap Shot sin ella (ver 9), Stealth fuera.
- Druida: `stun_main` = Pounce solo en felino acechando; `opener` = Cat Form sin forma, Prowl en felino, Ravage en felino acechando.
- Es una propuesta mía, como el resto del reparto.

## 9. Armas equipadas

Un candidato puede llevar `gear = "dagger"` o `gear = "shield"`: se salta si el personaje no lleva eso. El dato sale de la detección o, si el jugador lo fuerza en la pestaña Roles, de `TiboRoleBindCharDB.gear`.

- Detección (todas listadas para Forever 1.60.1 en la wiki, sin probar en el juego): [GetInventoryItemID](https://warcraft.wiki.gg/wiki/API_GetInventoryItemID) con las ranuras 16 (mano principal) y 17 (mano secundaria) de [InventorySlotID](https://warcraft.wiki.gg/wiki/InventorySlotID); [C_Item.GetItemInfoInstant](https://warcraft.wiki.gg/wiki/API_C_Item.GetItemInfoInstant) devuelve `itemEquipLoc`, `classID` y `subClassID`; daga = clase 2, subclase 15 según [ItemType](https://warcraft.wiki.gg/wiki/ItemType); escudo = `INVTYPE_SHIELD`. Evento [PLAYER_EQUIPMENT_CHANGED](https://warcraft.wiki.gg/wiki/PLAYER_EQUIPMENT_CHANGED).
- Si la detección falla y no hay valor forzado, no se filtra nada (comportamiento anterior).
- [TODO] Qué hechizos exigen daga o escudo viene de Classic, no de páginas de Forever: Ambush y Backstab (daga); Shield Bash, Shield Block, Shield Wall y Shield Slam (escudo).
- Límite: se resuelve al aplicar los binds, así que un cambio de arma en combate no surte efecto hasta salir. La alternativa sería la condición de macro `[equipped:…]`, que usa nombres de tipo de objeto localizados y no está verificada.
- No marcado: Holy Shield del paladín y otros hechizos con requisito de arma de otras clases.

## 10. Macros de ataque

Los roles `builder`, `finisher` y `dot` anteponen `/targetenemy [noharm][dead]` y, en las clases con `autoAttack = true` (pícaro, guerrero, paladín, druida, chamán, cazador), `/startattack [nostealth]`.

- Fuente: [Macro commands](https://warcraft.wiki.gg/wiki/Macro_commands), [/startattack](https://warcraft.wiki.gg/wiki/MACRO_startattack) y [/targetenemy](https://warcraft.wiki.gg/wiki/MACRO_targetenemy): ambas aceptan opciones entre corchetes y se pueden poner varias órdenes en líneas separadas. Las páginas no dicen a qué versiones aplican → [TODO] probar en el juego.
- `/targetenemy` no incluye unidades atacables pero no hostiles (según la wiki).
- `[nostealth]`: un autoataque en sigilo lo rompería antes del opener.
- Descartados por ahora (dependen del gusto del jugador): `/stopcasting` en el interrupt, `[@mouseover]` en curas y `/stopattack` en los controles.
- La página no da la longitud máxima de una macro; la más larga generada en las pruebas tiene unos 100 caracteres con nombres ficticios.

## 11. Visor en pantalla

Las barras de acción no reflejan los override bindings, así que el addon dibuja su propio panel (HUD.lua). No toca las barras del jugador.

- Qué hechizo saldría ahora: [SecureCmdOptionParse](https://warcraft.wiki.gg/wiki/API_SecureCmdOptionParse) evalúa las mismas condiciones que la macro (`[stance:3] 1; 2` devuelve el índice de la cláusula). Listado para Forever 1.60.1.
- Disponibilidad: [C_Spell.IsSpellUsable](https://warcraft.wiki.gg/wiki/API_C_Spell.IsSpellUsable) (por nombre, porque el ID de la tabla es de rango 1). Forever 1.60.1.
- Reutilización: [C_Spell.GetSpellCooldown](https://warcraft.wiki.gg/wiki/API_C_Spell.GetSpellCooldown) y [Cooldown:SetCooldown](https://warcraft.wiki.gg/wiki/API_Cooldown_SetCooldown) con `CooldownFrameTemplate`. Forever 1.60.1.
- Valores secretos, visto en el juego (pícaro 34, en combate): `Cooldown:SetCooldown` rechaza el inicio y la duración que devuelve `C_Spell.GetSpellCooldown` con "Secret values are only allowed during untainted execution for this argument". Fuera de combate funciona.
- Vía alternativa aplicada: [C_Spell.GetSpellCooldownDuration](https://warcraft.wiki.gg/wiki/API_C_Spell.GetSpellCooldownDuration) devuelve un objeto de duración y [Cooldown:SetCooldownFromDurationObject](https://warcraft.wiki.gg/wiki/API_Cooldown_SetCooldownFromDurationObject) lo pinta; ambas listadas para Forever 1.60.1. [TODO] La wiki marca la segunda como `AllowedWhenUntainted`, así que no está claro que el juego la acepte desde un addon en combate: hay que verlo. Si falla, el visor vuelve a los números y avisa una vez.
- Sin usar aún: los campos `isActive`, `isEnabled` e `isOnGCD` de `GetSpellCooldown` están marcados como nunca secretos; servirían para apagar el icono en reutilización si el barrido no fuera posible.
- Sin reutilización para objetos (poción, montura): solo el icono.
- Refresco: estado cada 0,2 s; reutilización con el evento `SPELL_UPDATE_COOLDOWN` (registrado con `pcall`).
- Capas con modificador: el visor consulta `IsShiftKeyDown`, `IsControlKeyDown` e `IsAltKeyDown` y el evento `MODIFIER_STATE_CHANGED` (sin buscar en la wiki para Forever → [TODO]). Una tecla sin bind en la capa pulsada sigue enseñando el de la capa base: supone que el juego, si `SHIFT-X` no tiene bind, usa el de `X` → [TODO] comprobar.
- Botón del minimapa: texturas 136430 (anillo), 136467 (fondo) y 136477 (resalte), con los tamaños y desplazamientos que usa LibDBIcon-1.0 en addons que ya funcionan en Forever; icono `Interface\Icons\INV_Misc_Key_03`, ruta usada por otros addons instalados.

## 12. Macros propias por rol

`TiboRoleBindCharDB.macros[rol]` guarda un texto que sustituye a la macro generada. Se enlaza igual que las generadas (botón seguro propio con `macrotext`), sin usar huecos de macro del juego.

- Límite de 255 caracteres: es el de las macros del juego; que `macrotext` tenga el mismo límite en Forever no está comprobado → [TODO].
- Icono y reutilización en el visor: de las líneas `/cast` y `/use`, el primer hechizo que `C_Spell.IsSpellUsable` da por lanzable; si ninguno, el primero. Las condiciones entre corchetes se evalúan con `SecureCmdOptionParse`.
- Varias líneas `/cast` seguidas (Riposte y luego Sinister Strike) es la forma habitual en Classic de "lanza A si se puede, si no B"; el juego muestra el mensaje de error de A cuando no se puede. No confirmado en Forever → [TODO].

## 13. Raciales por función

El rol `racial` se ha eliminado (quedan 19). Cada racial es el último candidato del rol de su función (`ns.RACIALS` en Roles.lua): Blood Fury y Berserking en `cd_offensive`, War Stomp en `stun_main`, Will of the Forsaken en `panic`, Stoneform en `defensive_minor`, Escape Artist en `mobility`, Shadowmeld y Perception en `utility`.

- El reparto es criterio propio, no sale de ninguna fuente.
- Las entradas `racial` de una plantilla guardada se borran al cargar; una línea exportada antigua que contenga `racial=` se rechaza al importar.
- Siguen sin verificar Cannibalize y las raciales de las dos razas Skyborne.
- Destello al pulsar: todas las teclas se enlazan ya con `SetOverrideBindingClick` a un botón seguro propio (antes los hechizos sin condiciones usaban `SetOverrideBindingSpell`), y el `PostClick` del botón avisa al visor. Es el único modo de saber que se pulsó una tecla enlazada. [TODO] comprobar en el juego que `PostClick` se dispara una sola vez por pulsación con "lanzar al pulsar la tecla" activado y desactivado, y con la rueda.

