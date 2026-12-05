# TiboRoleBind — Fase 1: investigación de API y hechizos

Fecha: 2026-11-24. Nada de esto se ha probado dentro del juego: son lecturas de código de addons publicados, de la wiki y de Wowhead.

Leyenda: **[V]** verificado en una fuente primaria (Blizzard o código de un addon de Forever publicado) · **[D]** documentado en warcraft.wiki.gg o en una página de Wowhead Forever, sin confirmar en código · **[?]** solo fuentes de fans o anécdotas · **[TODO]** sin verificar, hay que probarlo en el juego.

Limitaciones del método:
- El código de los addons se leyó a través de una herramienta que extrae fragmentos, no byte a byte. Las citas son fiables pero una ausencia ("no usa X") puede ser un fallo de extracción.
- Las listas de Wowhead Forever no se pudieron leer (carga dinámica). Los IDs se comprobaron abriendo `wowhead.com/forever/spell=<ID>` y viendo que la página mostraba el hechizo esperado. Los IDs candidatos salieron de Classic; solo figuran aquí los que abrieron en Forever con el nombre correcto.

---

## 1. Cliente e Interface

| Dato | Estado | Fuente |
|---|---|---|
| `## Interface: 16001` | [V] Everbind y BindPad Forever lo declaran; BindPad lo mantiene en su release del 12-nov (posterior al lanzamiento). La wiki lista Forever = 16001 / 1.60.1. | [Everbind.toc](https://raw.githubusercontent.com/rafaistos/Everbind/HEAD/Everbind.toc), [bindpad-forever](https://github.com/leehmanQQ/bindpad-forever), [TOC format](https://warcraft.wiki.gg/wiki/TOC_format) |
| ¿16001 es solo beta? | [?] Un único sitio de fans (gamgem) dice que el número "live" no está publicado. Nada lo corrobora. | [gamgem](https://gamgem.com/wow-forever/addons) |
| Carpeta de instalación `World of Warcraft/_forever_/Interface/AddOns/` | [?] Sitio de fans; el README de BindPad habla de `_classic_beta_` durante la beta. Compruébalo en tu instalación. | [wowforeverguides](https://wowforeverguides.com/addons/developers) |
| API moderna (namespaces `C_*`, valores secretos de Midnight activos) | [V] en comentarios y guardas de ambos addons (`issecretvalue`, "secret numbers" en combate). | código de Everbind y BindPad Forever |

Comprobación en el juego: `/dump GetBuildInfo()` (el 4.º valor es el número de interface).

## 2. API de bindings

| Función / evento | Estado | Notas |
|---|---|---|
| `SetOverrideBindingSpell(owner, isPriority, key, spellName)` | [V] | Everbind lo usa con `owner = frame propio`, `isPriority = false`. Se enlaza por **nombre**, no por ID. |
| `SetOverrideBindingClick(owner, isPriority, key, buttonName, "LeftButton")` | [V] | Everbind, sobre un `SecureActionButtonTemplate`. |
| `SetOverrideBindingItem(owner, isPriority, key, "item:<id>")` | [V] | Everbind usa el formato `"item:"..id` (la wiki solo documenta nombre o enlace). |
| `SetOverrideBindingMacro(owner, isPriority, key, macroName)` | [V] | Everbind. Requiere una macro real; no la necesitamos. |
| `ClearOverrideBindings(owner)` | [V] | Everbind. Restaura los binds del jugador. |
| `InCombatLockdown()` + `PLAYER_REGEN_ENABLED` | [V] | Ambos addons difieren el trabajo así. Todas las funciones de binding son `#nocombat`. |
| Botón seguro `type="macro"` + `macrotext` | [V] | Ambos addons lo usan en Forever. Límite de 255 caracteres; un macrotext no puede hacer `/click` a otro botón que ejecute macro [D]. |
| `useOnKeyDown` / `ActionButtonUseKeyDown` | [V] | BindPad: "Modern SecureActionButtonTemplate only fires when the click direction matches useOnKeyDown". Dos soluciones publicadas: BindPad fija el atributo `useOnKeyDown`; Everbind hace `b:RegisterForClicks(CVarBool("ActionButtonUseKeyDown") and "AnyDown" or "AnyUp")` y lo repite en `CVAR_UPDATE`. |
| Los override bindings no se guardan | [D] | Se pierden al recargar la UI: hay que reaplicarlos en cada login. |
| `isPriority` true vs false | [TODO] | Everbind usa `false` sin explicarlo. Propuesta: `false`, y probar convivencia con Everbind/Bartender. |

Fuentes: [Everbind.lua](https://github.com/rafaistos/Everbind), [BindPad.lua](https://github.com/leehmanQQ/bindpad-forever), [SetOverrideBinding](https://warcraft.wiki.gg/wiki/API_SetOverrideBinding), [SetOverrideBindingSpell](https://warcraft.wiki.gg/wiki/API_SetOverrideBindingSpell), [SetOverrideBindingClick](https://warcraft.wiki.gg/wiki/API_SetOverrideBindingClick), [SetOverrideBindingItem](https://warcraft.wiki.gg/wiki/API_SetOverrideBindingItem), [ClearOverrideBindings](https://warcraft.wiki.gg/wiki/API_ClearOverrideBindings), [SecureActionButtonTemplate](https://warcraft.wiki.gg/wiki/SecureActionButtonTemplate), [InCombatLockdown](https://warcraft.wiki.gg/wiki/API_InCombatLockdown).

## 3. API de hechizos, talentos y eventos

| Elemento | Estado | Notas |
|---|---|---|
| `C_Spell.GetSpellInfo(id)` (devuelve tabla), `C_Spell.GetSpellTexture`, `C_Spell.GetSpellSubtext` | [V] | Usados por ambos addons. Pueden devolver `nil` hasta que el dato esté en caché [?]. |
| `C_Spell.GetSpellName(id)` | [D] | Wiki; ningún addon leído lo usa. Alternativa segura: `C_Spell.GetSpellInfo(id).name`. |
| `GetSpellInfo` global | [?] | Un sitio de fans dice que no existe en el build 69913; Everbind solo lo tiene como fallback. **No usarlo.** |
| `IsSpellKnown` / `IsPlayerSpell` globales | [D] | Obsoletos desde 11.2; su eliminación en 12.0 no está confirmada. Ningún addon de Forever leído los usa. **No usarlos.** |
| `C_SpellBook.IsSpellKnown(id)` / `IsSpellInSpellBook(id)` | [D] | La wiki los lista para Forever 1.60.1. Ningún addon leído los usa → [TODO] probar. |
| `C_SpellBook.FindSpellBookSlotForSpell(id, true)` | [V] | BindPad lo usa: alternativa probada para saber si el personaje tiene un hechizo. |
| **Rangos de hechizo** | [V] | Forever tiene rangos estilo Classic, cada uno con su ID. BindPad: "casting a spell by name always casts the highest rank". Enlazar por nombre = rango más alto, que es lo que queremos. |
| Talentos | [V] | Árboles estilo Classic (3 por clase, desde nivel 10), doble especialización a nivel 40 (Blizzard). Internamente son grupos de `C_Traits` (comentario de BindPad). |
| `ACTIVE_TALENT_GROUP_CHANGED` | [V] | Registrado por Everbind y BindPad. |
| `PLAYER_TALENT_UPDATE`, `PLAYER_SPECIALIZATION_CHANGED`, `PLAYER_ENTERING_WORLD`, `PLAYER_LOGIN`, `UPDATE_BINDINGS` | [V] | Registrados por al menos uno de los dos. |
| `SPELLS_CHANGED` | [D] | Wiki: todas las versiones. Ningún addon leído lo registra → [TODO]. Es el candidato para "hechizo aprendido". |
| `LEARNED_SPELL_IN_TAB` | [D] **eliminado en 12.0** | No usarlo. Sustituto: `LEARNED_SPELL_IN_SKILL_LINE` [TODO]. |
| `TRAIT_CONFIG_UPDATED`, `CHARACTER_POINTS_CHANGED` | [D] | Wiki; sin confirmar en Forever → [TODO]. |

Registro de eventos sin confirmar: envolverlo en `pcall(frame.RegisterEvent, frame, "EVENTO")`, como hace Everbind.

Fuentes: [C_Spell.GetSpellInfo](https://warcraft.wiki.gg/wiki/API_C_Spell.GetSpellInfo), [C_SpellBook.IsSpellKnown](https://warcraft.wiki.gg/wiki/API_C_SpellBook.IsSpellKnown), [IsSpellKnown](https://warcraft.wiki.gg/wiki/API_IsSpellKnown), [LEARNED_SPELL_IN_TAB](https://warcraft.wiki.gg/wiki/LEARNED_SPELL_IN_TAB), [SPELLS_CHANGED](https://warcraft.wiki.gg/wiki/SPELLS_CHANGED), [Secret Values](https://warcraft.wiki.gg/wiki/Secret_Values), [Paladin deep dive](https://worldofwarcraft.blizzard.com/news/24302099), [Rogue deep dive](https://worldofwarcraft.blizzard.com/news/24310968).

## 4. Nombres de tecla

| Elemento | Estado | Notas |
|---|---|---|
| `BUTTON3`, `BUTTON4`, `BUTTON5`, `MOUSEWHEELUP`, `MOUSEWHEELDOWN` | [V] | Everbind: `mouseMap = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }` y `delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN"`. |
| Formato de modificadores `ALT-CTRL-SHIFT-TECLA` | [V] | `BuildKey` de Everbind concatena en ese orden: `ALT-`, `CTRL-`, `SHIFT-`. `META-` (Mac) no aparece → [TODO]. |
| Captura de tecla | [V] | `OnKeyDown(self, key)`, `OnMouseDown(self, button)`, `OnMouseWheel(self, delta)` (Everbind). `SetPropagateKeyboardInput` está restringido en combate [D]. |
| F1–F12 | [?] | Mouse Button Icons trata F10–F12 como salida de G HUB para el G502 (descripción en CurseForge; su código no es público). |
| **F13–F24** | [?] **no fiable** | Hilos del foro de Blizzard (2019 y 2022): no funcionan en Windows. Una anécdota de 2019 dice que F13–F19 sí funcionan en macOS con teclado Apple. Nada reciente. → [TODO] probar en el equipo donde juegas. |
| Teclas ISO español (`º ' ¡ ` + ç ´ ñ < -`) | [TODO] | No hay lista oficial. WoW informa del carácter de la distribución, no de la posición física, y con errores conocidos en teclas no-US. No existe API de scancodes ni de detección de distribución. |
| `BUTTON6+`, `NUMPAD*`, prefijo `META` | [TODO] | Sin fuente. |

Consecuencia de diseño: la distribución Español ISO solo puede aportar la **geometría y las etiquetas**; el nombre que WoW da a cada tecla hay que **calibrarlo capturándolo** con `OnKeyDown`. La calibración es obligatoria para las teclas no alfanuméricas, no un extra.

Fuentes: [SetBinding](https://warcraft.wiki.gg/wiki/API_SetBinding), [OnKeyDown](https://warcraft.wiki.gg/wiki/UIHANDLER_OnKeyDown), [F13–F24 (2019)](https://us.forums.blizzard.com/en/wow/t/suggestion-f13-f24-keys/207411), [teclas no-US (2022)](https://eu.forums.blizzard.com/en/wow/t/non-us-characters-not-working-with-key-bindings/364193).

## 5. Addons de referencia

| Addon | Código leído | Licencia | Lo relevante |
|---|---|---|---|
| [Everbind](https://github.com/rafaistos/Everbind) 0.2.0 | Sí | MIT | Override bindings con los cuatro `SetOverrideBinding*`, cola en combate (`pendingApply`), captura de teclas. SavedVariables por personaje. Es el modelo más cercano a nuestro módulo Apply. |
| [BindPad Forever](https://github.com/leehmanQQ/bindpad-forever) 1.2.0 | Sí | **Sin licencia** (All Rights Reserved) | Usa `SetBinding` + `SaveBindings` (bindings permanentes, justo lo que no queremos). Aporta el conocimiento de rangos, `useOnKeyDown` y `issecretvalue`. No se puede copiar código. |
| [Keysmith](https://www.curseforge.com/wow/addons/keysmith) 1.0.4 | **No** (sin repositorio público) | GPLv3 | Solo la página: US, UK, DE, FR, Dvorak, Colemak — **no tiene Español ISO**. Tiene "Calibrate". Cómo lo hace: desconocido. |
| [Mouse Button Icons](https://www.curseforge.com/wow/addons/mouse-button-icons) 1.3.1 | **No** (sin repositorio público) | MIT | Solo muestra iconos; no enlaza nada. Opción G502: G6/G7/G8 → F10/F11/F12 desde G HUB. No explica por qué esas teclas. |

Para leer Keysmith y Mouse Button Icons habría que descargar sus zip de CurseForge; no lo he hecho sin tu permiso.

## 6. Hechizos de Forever

Los IDs son los de **rango 1** (o el único verificado). Como se enlaza por nombre y eso lanza el rango más alto, basta un ID por hechizo para obtener el nombre localizado. Nivel y árbol vienen de la wiki de fans [D] salvo donde se cita a Blizzard.

### Pícaro

Estado: IDs [D] (página de Wowhead Forever abierta con ese nombre), niveles [?] salvo donde pone (Blizzard).

| Hechizo | ID | Nivel / talento | Notas |
|---|---|---|---|
| Kick | 1766 | 12 | Rangos 2–4: 1767, 1768, 1769 |
| Kidney Shot | 408 | 30 | |
| Gouge | 1776 | 6 | La página de Forever dice que aturde 4 s y da 1 punto de combo |
| Evasion | 5277 | 8 | |
| Vanish | 1856 | 22 | |
| Sprint | 2983 | 10 | |
| Blind | 2094 | 34 | |
| Feint | 1966 | 16 | |
| Sinister Strike | 1752 | 1 | |
| Backstab | 53 | 4 | |
| Eviscerate | 2098 | 1 | |
| Slice and Dice | 5171 | 10 | |
| Rupture | 1943 | 20 | |
| Garrote | 703 | 14 | |
| Cheap Shot | 1833 | 26 | |
| Ambush | 8676 | 18 | |
| Blade Flurry | 13877 | Talento Combate | |
| Adrenaline Rush | 13750 | Talento Combate | |
| Cold Blood | 14177 | Talento Asesinato (medalla de 16 puntos, Blizzard) | |
| Sap | 6770 | 10 | Ya no rompe el sigilo (Blizzard) |
| Stealth | 1784 | 1 | |
| Shank (nuevo) | 1329549 | 24 | No aparece en el deep dive de Blizzard |
| Mutilate (nuevo, talento 21 pts) | TODO | | Candidatos sin confirmar: 1329, 1241582 |
| Venom (nuevo, talento 31 pts) | TODO | | Candidato sin abrir: 1329328 |

### Paladín

Estado: IDs [D], niveles [?] salvo donde pone (Blizzard).

| Hechizo | ID | Nivel / talento | Notas |
|---|---|---|---|
| Hammer of Justice | 853 | 8 | Aturdimiento; **el paladín no tiene interrupción** |
| Repentance | 20066 | Talento Reprensión (Blizzard) | |
| Purify | 1152 | 8 | |
| Cleanse | 4987 | 42 | |
| Divine Shield | 642 | 34 | |
| Divine Protection | 498 | 6 | |
| Lay on Hands | 633 | 10 | CD 20 min (Blizzard) |
| Blessing of Freedom | 1044 | 18 | |
| Blessing of Protection | 1022 | 10 | |
| Flash of Light | 19750 | 20 | |
| Holy Light | 635 | 1 | |
| Holy Strike | 679 | 6, base (Blizzard) | Rango sin confirmar; otros IDs: 678, 680, 1866, 2495, 5569, 10332 |
| Judgement | 20271 | 4 | No consume el Sello (Blizzard) |
| Seal of Righteousness | 21084 | 1 | |
| Seal of the Crusader | 21082 | 6 | |
| Seal of Fury (nuevo) | TODO | 10 (Blizzard) | 20163 o 1311649, ambos abren |
| Seal of Justice | 20164 | 22 | |
| Seal of Light | 20165 | 30 | |
| Seal of Wisdom | TODO | 38 | 20166 o 20168 |
| Seal of Command | 20375 | Talento Reprensión | |
| Exorcism | 879 | 20 | [TODO] si sigue limitado a no-muertos/demonios |
| Hammer of Wrath | 24275 | 44 | |
| Consecration | 26573 | 20, base (Blizzard) | |
| Blessing of Might / Wisdom / Kings | 19740 / 19742 / 20217 | 4 / 14 / 20 | |
| Blessing of Sacrifice | 6940 | 46 | |
| Greater Blessing of Kings / Might / Wisdom | 25898 / 25782 / 25894 | 60 / 52 / 54 | |
| Holy Shock | 20473 | Talento Sagrado (21 pts) | |
| Divine Favor | 20216 | Talento Sagrado (16 pts) | |
| Righteous Fury | 25780 | 10 | |

No existen en Forever (los IDs de Classic dan 404 y/o Blizzard lo dice): Blessing of Sanctuary (eliminada), Blessing of Salvation (pasa a "Mass Salvation", aún no activa), Blessing of Light, Avenging Wrath. No se encontró ningún CD ofensivo de paladín.

### Raciales (IDs abiertos en Wowhead Forever)

Blood Fury 20572 · War Stomp 20549 · Will of the Forsaken 7744 · Berserking 20554 · Stoneform 20594 · Shadowmeld 20580 · Escape Artist 20589 · Perception 20600.
[TODO]: Cannibalize, raciales de las dos razas Skyborne (nuevas), y qué raza tiene cada racial tras el rediseño.

### Pociones, vendas y monturas

- Vendas y pociones son **objetos** [D]; las pociones de sanación ahora se fabrican con Primeros Auxilios [?]. Se enlazan con `SetOverrideBindingItem(..., "item:<id>")` o con `/use item:<id>` en un macrotext. Los IDs de objeto no están verificados → [TODO] lista de candidatos por nivel.
- Monturas: objetos + habilidad de equitación estilo Classic [?]; el paladín tiene Summon Warhorse/Charger como hechizos [D]. Si existe `C_MountJournal` en Forever: [TODO]. Lo seguro es que el jugador elija su montura (objeto o hechizo) en los ajustes de personaje.

Fuentes: [Wowhead Forever](https://www.wowhead.com/forever/spell=1767/kick), [Rogue abilities (Forever)](https://warcraft.wiki.gg/wiki/Rogue_abilities_(Forever)), [Paladin abilities (Forever)](https://warcraft.wiki.gg/wiki/Paladin_abilities_(Forever)), [razas](https://news.blizzard.com/en-us/article/24304075), [monturas](https://www.method.gg/wow-forever/how-to-get-a-mount-in-wow-forever-cost-requirement-and-mount-options).

## 7. Logitech G502 X Plus

- La guía oficial que encontré ([QSG en PDF](https://logitech.com/assets/66193/3/g502-x-artanis-web-qsg.pdf)) **no contiene el diagrama numerado 1–16**; la ficha técnica habla de "13 controles programables". Usaré tu numeración tal cual, pero no he podido contrastarla. Si tienes el enlace o la imagen, la añado como fuente.
- Nativos para WoW: clic central, botones 4 y 5, rueda [V por los nombres; inferencia en cuanto al hardware].
- G6–G9 y la inclinación de rueda: necesitan asignación en G HUB [inferencia; hilos de otros ratones indican que WoW no lee la inclinación].

**Propuesta para inclinar rueda ←/→: `F8` y `F9`.** Contiguas a F10–F12, sin uso en tu plantilla y sin las dudas de F13+. Inconvenientes: pisan lo que tengas en F8/F9 dentro del juego (el override manda), y si juegas en macOS las teclas F pueden estar capturadas por el sistema según los ajustes de teclado. Alternativa si prefieres no gastar teclas F: `CTRL-ALT-F10` y `CTRL-ALT-F11`. F13/F14 solo si la prueba en tu equipo sale bien (la evidencia en contra es de Windows).

## 8. Consecuencias para el diseño

1. **Datos por ID, nombres en tiempo de ejecución.** Tu cliente está en español y `SetOverrideBindingSpell` y `/cast` usan el nombre localizado. La tabla de clase guarda IDs (rango 1) y el nombre se resuelve con `C_Spell.GetSpellInfo(id).name`. Es también el formato que necesita el addon de timeline.
2. **Un solo mecanismo de aplicación:** hechizo simple → `SetOverrideBindingSpell`; todo lo demás (@player, @focus, poción, racial, montura) → botón seguro con `macrotext` + `SetOverrideBindingClick`. No se crean macros reales (límite 120/18).
3. **"¿Lo conoce el personaje?"** `C_SpellBook.IsSpellKnown(id)` si existe; si no, `C_SpellBook.FindSpellBookSlotForSpell(id, true)`. [TODO] confirmar que el ID de rango 1 sigue contando como conocido cuando se aprende un rango superior (BindPad dice que cada rango permanece en el libro).
4. **Reaplicar** en `PLAYER_LOGIN`/`PLAYER_ENTERING_WORLD`, `ACTIVE_TALENT_GROUP_CHANGED`, `PLAYER_TALENT_UPDATE` y `SPELLS_CHANGED`, agrupando ráfagas, y siempre fuera de combate.
5. **Nada de leer cooldowns ni valores de combate:** así los "valores secretos" de Midnight no nos afectan.

## 9. Ambigüedades de la plantilla que tienes que decidir

1. **`interrupt` del paladín = Hammer of Justice** y **`stun_main` = Repentance**: el paladín no tiene interrupción, y con tu tabla el aturdimiento real queda en "interrupt". ¿Lo dejo como lo has escrito o intercambio (HoJ en `stun_main`, `interrupt` vacío o Repentance)?
2. **`maintain_buff` = "Seal"**: hay siete Sellos. ¿Orden fijo de candidatos (p. ej. Command → Righteousness) o elección por personaje? Lo mismo para **`utility` = "Blessings"**.
3. **`cc_quick` del paladín = Cleanse** se aprende a nivel 42; propongo Cleanse → Purify como candidatos.
4. **Gouge** ahora aturde 4 s según Wowhead Forever; sigue encajando en `cc_quick`, pero quizá cambie tu reparto.
5. **Interrupt @focus (era `Shift+4`; ahora `Shift+rueda arriba`)**: que exista foco en Forever es probable (cliente moderno) pero es [TODO].
6. **Mutilate, Venom y Shank** no están en tu plantilla; ¿en qué roles los quieres (builder / finisher)?
7. **¿En qué sistema juegas (Windows o macOS)?** Decide la respuesta sobre F13+, la ruta de instalación y las instrucciones de G HUB.
8. **Keysmith ya cubre distribuciones + calibración** (sin Español ISO). ¿Sigue teniendo sentido el módulo de teclado completo en el MVP, o empezamos solo con ES ISO + calibración por captura?

## 10. Comprobaciones para hacer en el juego (cierran casi todos los TODO)

```
/dump GetBuildInfo()
/dump C_SpellBook.IsSpellKnown(1766), C_SpellBook.IsSpellInSpellBook(1766)
/dump C_Spell.GetSpellInfo(1766)
/dump GetSpellInfo, IsSpellKnown, IsPlayerSpell
/dump C_MountJournal and C_MountJournal.GetNumMounts()
/dump C_Spell.GetSpellInfo(20163), C_Spell.GetSpellInfo(1311649)
/dump C_Spell.GetSpellInfo(20166), C_Spell.GetSpellInfo(20168)
/run local f=CreateFrame("Frame",nil,UIParent) f:SetAllPoints() f:EnableKeyboard(true) f:SetScript("OnKeyDown",function(s,k) print(k) if k=="ESCAPE" then s:Hide() end end) f:SetScript("OnMouseDown",function(s,b) print(b) end)
```

La última imprime el nombre que WoW da a cada tecla o botón del ratón que pulses (Escape para salir): sirve para las teclas ISO, F13+ y para ver si la inclinación de la rueda llega al juego. No muestra el orden de los modificadores (devuelve la tecla sola). `/focus` sobre un objetivo confirma si existe el foco.
