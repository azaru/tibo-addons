# TiboRoleBind — Fase 8: librerías, lo que trae el cliente y apertura a otros addons

Investigación web del 2026-11-26 (tres agentes de búsqueda más dos de verificación). Lo que no se pudo abrir o confirmar está marcado. Nada de esto se ha probado dentro del juego.

## 1. El cliente de Forever

- Forever usa el TOC `16001` y el tipo de juego `forever`, alias `camelot` (`WOW_PROJECT_ID` 18). Sufijos de TOC aceptados: `_Forever.toc` y `_Camelot.toc`. Fuente: [Patch 1.60.1/API changes](https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes), [TOC format](https://warcraft.wiki.gg/wiki/TOC_format).
- Según el resumen de la wiki de las notas de Blizzard, Forever "comparte la arquitectura de interfaz" del juego actual (casi todas las API de la 12.1.5) y aplica los valores secretos de Midnight. Fuente: [Patch 1.60.1/API changes/notes](https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes/notes). Los mensajes originales de Blizzard no se abrieron.
- Presentes en la rama `forever` de [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source) (build 71139), según la búsqueda de un agente: `EventRegistry` y `CallbackRegistryMixin`, la API de ajustes (`Settings.RegisterCanvasLayoutCategory`, `RegisterAddOnCategory`, `OpenToCategory`), `AddonCompartmentFrame`, `MenuUtil`, `C_KeyBindings`, `C_ClickBindings`, modo edición. `InterfaceOptions_AddCategory` no aparece.
- Campos del TOC para el menú de addons: `AddonCompartmentFunc` (obligatorio para que salga la entrada), `IconTexture`. Fuente: [TOC format](https://warcraft.wiki.gg/wiki/TOC_format).
- Valores secretos: no admiten aritmética ni comparación; `issecretvalue(v)` los detecta; las reutilizaciones se pintan con objetos de duración (`C_Spell.GetSpellCooldownDuration`, `Cooldown:SetCooldownFromDurationObject`), que es lo que ya hace el visor. Fuente: [Secret Values](https://warcraft.wiki.gg/wiki/Secret_Values), [GetSpellCooldownDuration](https://warcraft.wiki.gg/wiki/API_C_Spell.GetSpellCooldownDuration).
- `SetOverrideBindingClick` no se puede llamar en combate (desde la 2.0). **Sin verificar**: si Forever añade restricciones nuevas a los atajos de sustitución o a los macros seguros.

## 2. Librerías

"Forever" = CurseForge lista un archivo para ese cliente; no se abrió ningún `.toc` para confirmar el número de interfaz.

| Librería | Última versión vista | Licencia (según la página) | Forever |
|---|---|---|---|
| LibStub | 1.0.2 (2016), congelada | Dominio público | Va incrustada en las demás |
| CallbackHandler-1.0 | 1.0.9 (2022) | BSD | No listado |
| Ace3 | r1403 (2026-08-12) | BSD estilo Ace3 | Sí |
| LibDataBroker-1.1 | 1.1.4 (2009), congelada | CurseForge dice "todos los derechos reservados"; sin confirmar en el código | No listado |
| LibDBIcon-1.0 | 12.1.2 (2026-10-21) | BSD estilo Ace3 | Sí |
| LibSharedMedia-3.0 | 12.1.3 (2026-10-21) | Sin confirmar | Sí |
| LibActionButton-1.0 | 0.62 (2026-08-12) | BSD | Sí |
| LibEditMode | 19 (2026-11-03) | Propia, "todos los derechos reservados"; se puede incrustar sin modificar | Sí (notas de versión) |
| Masque | 12.1.8 (2026-11-02) | Propia | Sí, lista 1.60.1 |
| LibKeyBound-1.0 | Sin confirmar | Sin confirmar | No localizado |

Otras vistas de pasada: RGX-Framework (MIT, declara 16001), GaarForever, WowApiLib (herramienta que compara la API documentada con la real en 1.60.1). No apareció ninguna librería para abstraer valores secretos.

## 3. Cómo abren su API otros addons

- Tabla global con versión en la ruta y nombre de quien llama en cada función: `Auctionator.API.v1.*` (visto en código de terceros; su wiki no cargó). Otros nombres vistos en una auditoría de conflictos: `Baganator.API`, `Syndicator.API`, `ShortestPathForever.API`. Fuente: [cjber/commissions-forever#39](https://github.com/cjber/commissions-forever/issues/39).
- Los consumidores declaran `OptionalDeps` y llaman con `pcall`.
- LibDataBroker: objetos con `type = "launcher"` o `"data source"`. Fuente: [Data Specifications](https://github.com/tekkub/libdatabroker-1-1/wiki/Data-Specifications).
- Masque: `LibStub("Masque", true)`, `Masque:Group(addon, grupo)`, `Group:AddButton(botón, regiones, tipo, estricto)`; regiones `Icon`, `Cooldown`, `Normal`…; tipos `"Action"`, `"Aura"`… **Sin verificar**: si acepta un `Frame` que no sea botón. Fuente: [wiki de Masque](https://github.com/SFX-WoW/Masque/wiki).
- LibEditMode: `AddFrame(frame, callback, posiciónPorDefecto)`. Su modelo documentado es ir incrustada; no se encontró que funcione como addon aparte.

## 4. Competencia

No apareció ningún addon que asigne teclas por rol entre clases. Lo más cercano: [Clicked](https://www.curseforge.com/wow/addons/clicked) (GPL-3.0, condiciones de carga por clase y talento) y [BindPad Forever](https://www.curseforge.com/wow/addons/bindpad-forever). Es ausencia de resultados en búsquedas limitadas.

## 5. Empaquetado (pendiente)

[BigWigsMods/packager](https://github.com/BigWigsMods/packager):

- Lee `.pkgmeta` en la raíz del repositorio; directivas `package-as`, `ignore`, `move-folders`, `plain-copy`.
- Variables de entorno actuales (leídas en `release.sh`): `CF_API_TOKEN`, `GH_API_TOKEN` o `GITHUB_API_TOKEN`, `WAGO_API_TOKEN`, `WOWI_API_TOKEN`. `CF_API_KEY` y `GITHUB_OAUTH` están marcadas como obsoletas.
- Campos del TOC (README): `X-Curse-Project-ID`, `X-WoWI-ID`, `X-Wago-ID`.
- `-t` fija la raíz del repositorio y debe contener `.git`.
- No se pudo verificar cómo se empaqueta un addon que vive en una subcarpeta del repositorio, así que el addon se movió a la raíz (el caso estándar) y se añadieron `.pkgmeta` y `.github/workflows/release.yml`, este último según el ejemplo de la wiki del empaquetador. **Sin probar**: no hay repositorio en GitHub ni identificadores de proyecto todavía.

## 6. Qué se ha hecho con esto

- `TiboRoleBind.API.v1` ([docs/api.md](api.md)) con un despachador propio: el contrato es el mismo que tendría sobre `CallbackRegistryMixin` y no depende de algo sin probar en el juego.
- Entrada en el menú de addons del minimapa y página en los ajustes del juego.
- Sin incrustar nada: lanzador de LibDataBroker y aspecto de Masque solo cuando el jugador los tiene.
- LibEditMode no se usa: su modelo es ir incrustada, su licencia no es libre y el visor ya se mueve arrastrando.

## 7. Comprobación de los `TODO` contra el código de Blizzard

Hecha el 2026-11-26 leyendo ficheros sueltos de la rama `forever` de [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever) (carpeta `Interface/AddOns`) y páginas de warcraft.wiki.gg. Las citas llegaron resumidas por la herramienta de lectura, así que pueden estar ligeramente parafraseadas. "Presente" significa que está en el código o la documentación de Blizzard para 1.60.1, no que se haya probado en el juego.

| Qué | Resultado | Dónde |
|---|---|---|
| `SetClampedToScreen`, `SetToplevel`, `GetEffectiveScale` | Presentes | `Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation.lua` |
| `GetCursorPosition`, `GetBindingAction(tecla[, checkOverride])`, `GetBindingKey`, `SecureCmdOptionParse`, `SetOverrideBindingClick`, `ClearOverrideBindings` | Presentes, etiquetados para Forever | wiki |
| `GetBindingAction` sin `checkOverride` | Solo consulta los atajos propios del jugador; devuelve `""` si no hay | [wiki](https://warcraft.wiki.gg/wiki/API_GetBindingAction) |
| `C_Spell.IsSpellInRange` | Devuelve booleano o `nil`; no marcado como secreto | `SpellDocumentation.lua` |
| `C_Spell.IsSpellUsable` | Devuelve `isUsable`, `insufficientPower`; no marcados como secretos | `SpellDocumentation.lua` |
| `C_Spell.GetSpellLevelLearned`, `GetSpellCooldownDuration`, `GetSpellTexture`, `GetSpellInfo` (acepta nombre) | Presentes | `SpellDocumentation.lua` |
| `C_SpellBook.IsSpellKnown(spellID, spellBank)`; `Enum.SpellBookSpellBank.Pet = 1` | Presentes | `SpellBookDocumentation.lua`, `SpellBookConstantsDocumentation.lua` |
| `C_SpecializationInfo.GetSpecializationInfo` | El 7.º valor es `pointsSpent` (número), sin descripción | `SpecializationInfoDocumentation.lua` |
| `GetNumSpecializations` | Global, etiquetado para Forever | [wiki](https://warcraft.wiki.gg/wiki/API_GetNumSpecializations) |
| `PET_ATTACK_TEXTURE`, `PET_FOLLOW_TEXTURE` | Presentes (`Ability_GhoulFrenzy`, `Ability_Tracking`) | `Blizzard_ActionBar/Shared/PetActionBar.lua` |
| Comandos de mascota, `CANCELFORM`, `STARTATTACK`, `STOPATTACK`, `STOPCASTING` | Registrados como comandos seguros; el texto (`/petattack`…) no está en ese código | `Blizzard_ChatFrameBase/Shared/SlashCommands.lua` |
| Menú de addons | Se carga para Forever; llama a la función con el nombre del addon y el botón | `Blizzard_Minimap` |
| `Settings.RegisterCanvasLayoutCategory`, `RegisterAddOnCategory` | Presentes; la primera devuelve la categoría | `Blizzard_Settings_Shared/Blizzard_Settings.lua` |

**Sin verificar**: `OnReceiveDrag`, `CooldownFrameTemplate`, los nombres de los comandos de atajo (`MOVEFORWARD`…) y los textos `BINDING_NAME_*` (no están en ese repositorio), `/targetenemy` (solo se vio `TARGET_NEAREST_ENEMY`), `IsShiftKeyDown` y hermanas (solo por la página de `IsModifierKeyDown`), `GetTalentTabInfo` en Forever, y si `UnitClass` responde durante la carga.

## 8. Segunda búsqueda: nombres de atajos, comandos, AZERTY y G502 X

Hecha el 2026-11-26. Casi nada se pudo confirmar para Forever.

- **Comandos de atajo** (`MOVEFORWARD`, `STRAFELEFT`, `ACTIONBUTTON1`, `CAMERAZOOMIN`…): están en [BindingID](https://warcraft.wiki.gg/wiki/BindingID), que dice estar "al día de la 5.3" y no etiqueta clientes. Los textos `BINDING_NAME_*` no se pudieron ver: `GlobalStrings` no está en el repositorio de código de Blizzard consultado.
- **Comandos de macro**: `/petattack`, `/petfollow`, `/petpassive`, `/targetenemy`, `/cancelform`, `/startattack`, `/stopattack` y `/stopcasting` figuran en [Macro commands](https://warcraft.wiki.gg/wiki/Macro_commands), sin etiqueta de cliente. La página no dice que `/cancelform` quite la Forma de las Sombras.
- **`OnReceiveDrag`**: documentado en [UIHANDLER_OnReceiveDrag](https://warcraft.wiki.gg/wiki/UIHANDLER_OnReceiveDrag), sin etiqueta de cliente.
- **`CooldownFrameTemplate`**: no se encontró ningún fichero con ese nombre en la rama `forever` del código de Blizzard (se listaron `Blizzard_SharedXML`, `Blizzard_FrameXML`, `Blizzard_ActionBar` y `Blizzard_FrameXMLBase`). Puede estar definido en otro sitio; el visor ya lo crea dentro de un `pcall`.
- **Teclas en AZERTY**: no se encontró ninguna fuente sobre qué nombre da el juego a cada tecla (letras, fila de números, signos). Indicio indirecto de que los franceses se mueven con ZQSD: [JudgeHype](https://worldofwarcraft.judgehype.com/generalites_controles/). Los perfiles AZERTY y QWERTZ y sus plantillas por defecto descansan en la suposición de que el nombre sigue a la letra impresa.
- **G502 X**: la [guía de instalación de Logitech](https://logitech.com/assets/66193/3/g502-x-artanis-web-qsg.pdf) numera así: G4 y G5 los laterales del pulgar, G6 el del fondo del pulgar (cambio de DPI), G7 y G8 los de junto al clic izquierdo, G9 el de abajo detrás de la rueda (cambio de perfil), las inclinaciones de la rueda sin número, y el de arriba detrás de la rueda no programable. **Discrepancia**: los nombres que usa TiboRoleBind para los demás botones (G5, G7, G8, G10, G11) salen de capturas de G HUB de un usuario y no coinciden con esa guía; no se ha visto cómo llama G HUB al G9.

## 9. Talentos y habilidades nuevos de Forever

Búsqueda del 2026-11-26 en [method.gg](https://www.method.gg/wow-forever/all-class-spells/paladin) (IDs, rango, nivel, marca de talento; sin descripciones), las guías de [warcrafttavern.com](https://www.warcrafttavern.com/forever/guides/) (para qué se usa cada cosa) y las páginas de habilidades de la wiki (nombres y árbol, sin IDs). method.gg se leyó resumido, así que las listas no son exhaustivas.

| Clase | Habilidad | ID (rango 1) | Tipo | Para qué sirve | Fuentes |
|---|---|---|---|---|---|
| Paladín | Swift Judgement | 1310994 | Talento de Protección, nivel 25 | Relanza Judgement al instante; se usa para volver a provocar | method.gg, Tavern, wiki |
| Paladín | Oath of Light | 1328548 | Talento de Sagrado, nivel 25 | Una cura llega también a un segundo aliado; no se dice si se lanza | method.gg, Tavern |
| Paladín | Light's Vigil | 1310911 o 1310909 | Talento de Sagrado, nivel 40 | Única cura en área; **las fuentes no coinciden en el ID** | method.gg / Tavern |
| Chamán | Lava Burst | 408490 | Talento de Elemental | "Define la especialización": se lanza siempre que está disponible, con Lightning Bolt de relleno | Tavern; forever.warcraftdb.com solo confirma el nombre; no está en method.gg |
| Chamán | Rage of the Farseer | 425336 | Talento de Mejora, nivel 40 | Bloodlust personal; ya está en `cd_offensive` | method.gg, Tavern, wiki |
| Cazador | Black Arrow | 3674 | Talento, nivel 50 | Sin uso descrito en la guía | solo method.gg |
| Sacerdote | Divine Grace, Confounding Flash, Contingency Plan, Chastise, Dark Sacrifice | 1277370, 1277455, 1277462, 1277331, 1277324 | Raciales, niveles 10 a 20 | Quitar Weakened Soul; control de emergencia; escudo y cura; control de humanoides; maná | method.gg, Tavern |

Otras respuestas:

- **Provocación del paladín**: no se encontró ninguna propia. La guía de Protección provoca con Judgement bajo Seal of Fury y repite con Swift Judgement.
- **Intimidation del cazador**: la guía de Bestias dice que aturde y da un crítico a la mascota; sigue habiendo fuentes que dicen solo crítico.
- **Lacerate del druida**: talento según method.gg, la wiki y la guía de Feral.
- **Guerrero**: lo nuevo que apareció (Reckless Swings 1329555, Tactical Mastery 1310185) parece pasivo; nada nuevo que necesite tecla.
- **Pícaro, mago, brujo, druida**: nada activo nuevo que falte, salvo utilidades de base (venenos, teletransportes, invocaciones).

**No se ha cambiado ninguna tecla con esto**: las candidatas (Swift Judgement, Lava Burst, las raciales de sacerdote) desplazarían a un hechizo que ya tiene sitio, y eso es una decisión de diseño. Solo se han actualizado las notas de las tablas de clase.

## 10. Primera comprobación dentro del juego (`/trb check`)

Informe del 2026-11-26: pícaro de nivel 34, cliente 1.60.1 build 71139, en inglés, teclado español, G502 X, con Hekili Forever.

**Confirmado en el juego**

- Existen todas las funciones que usa TiboRoleBind (`C_Spell.*`, `C_SpellBook.*`, `GetBindingAction`, `GetBindingKey`, `IsShiftKeyDown`, `SecureCmdOptionParse`, `issecretvalue`, la API de ajustes, el menú de addons, `EventRegistry`, `C_KeyBindings`, los iconos de la barra de mascota). Solo falta `GetTalentTabInfo`, como se esperaba.
- `CooldownFrameTemplate` existe y tiene `SetCooldownFromDurationObject`; `OnReceiveDrag` se acepta.
- `UnitClass` responde mientras se cargan los ficheros del addon.
- Los comandos de atajo (`MOVEFORWARD`, `STRAFELEFT`, `ACTIONBUTTON1`, `CAMERAZOOMIN`…) responden y tienen texto `BINDING_NAME_*`.
- `C_Spell.IsSpellUsable` devuelve dos booleanos legibles fuera de combate; `IsSpellInRange` devuelve `nil` sin objetivo; `GetSpellCooldownDuration` devuelve un objeto.
- `C_Spell.GetSpellLevelLearned` responde para un hechizo aún no aprendido (34 para Blind).
- `WOW_PROJECT_ID` es 18.

**Fallo encontrado**

- La detección de árbol no funcionaba: el cliente tiene una sola "especialización" por clase (`"Rogue"`, 0 puntos; las ranuras 2 y 3 vacías). Los talentos están en `C_Traits`, y saber de qué árbol es cada nodo exige una tabla de todos los talentos. Hekili Forever tiene esa tabla y publica su resultado en `Hekili.State.spec.key`; TiboRoleBind lo usa ahora cuando Hekili está instalado y encendido. Sin Hekili, el árbol se elige a mano. El informe incluye desde ahora cuántos árboles de `C_Traits` hay y los puntos de cada uno, por si permiten detectarlo sin Hekili.

**Sigue pendiente** (solo se ve jugando): todo lo que ocurre en combate, los macros, los anillos de Hekili, Masque, y las clases distintas del pícaro.

**Segundo informe, el mismo día, tras el arreglo**

- `Hekili tree: combat` y `tree detected: 2`: la detección a través de Hekili funciona.
- `trait trees: 1111: 54 nodes, 28 points`: los talentos de la clase son un único árbol de `C_Traits`, no uno por pestaña, así que los puntos por pestaña no salen de ahí sin una tabla de talentos. La dependencia de Hekili para "automático" se queda.

**Nota del 2026-12-20.** Sí salen: ese árbol de `C_Traits` está partido en un grupo por pestaña (`C_Traits.GetGroupDisplayInfoByTreeID`, ordenados por `orderIndex`; los `groupIDs` de cada nodo dicen su pestaña), visto en juego en un pícaro el 2026-12-10 (`TiboHekiliPacks/Dump.lua`). Desde entonces, sin respuesta de Hekili, "automático" toma la pestaña con más puntos (`Apply.lua`), y `/trb check` muestra la línea "talent tabs". Sin probar: otras clases.

