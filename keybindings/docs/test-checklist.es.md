# RoleBind: checklist de pruebas en el juego

Activa los errores de Lua antes de empezar: `/console scriptErrors 1`.

Carga
- [ ] El addon aparece en la lista y no sale como "obsoleto".
- [ ] Al entrar no hay errores de Lua y aparece el aviso "roles without a bind: …".
- [ ] `/dump C_SpellBook.IsSpellKnown(1766)` (pícaro) o `(853)` (paladín) devuelve `true`/`false`, no un error.

Listado
- [ ] `/rolebind list` muestra 26 líneas con los nombres de hechizo **en el idioma del cliente**.
- [ ] Los hechizos que el personaje aún no tiene salen como `empty`.
- [ ] Con un hechizo de varios rangos aprendidos (p. ej. Kick rango 2), el rol sigue resuelto.

Binds
- [ ] Los botones de pulgar lanzan el builder (detrás) y el finisher (delante), y la tecla `2` el dot, aunque la barra de acción tenga otra cosa.
- [ ] Rueda arriba/abajo y clic de rueda lanzan su rol.
- [ ] F7–F12 (desde G HUB) lanzan su rol; F7 (detrás de la rueda) y F12 no tienen rol hasta que se lo pongas.
- [ ] Paladín: clic de rueda lanza Flash of Light sobre ti con un enemigo seleccionado.
- [ ] `Shift+rueda arriba` lanza el interrupt sobre el foco (`/focus` antes). Si `/focus` no existe en Forever, anótalo.
- [ ] Raciales: en un personaje cuya clase no tenga hechizo para el rol de su racial (p. ej. orco pícaro sin Adrenaline Rush: Blood Fury en CD ofensivo), el rol muestra la racial y la tecla la lanza. Si la clase ya lo tiene, gana el de la clase.
- [ ] La racial aparece entre los iconos de "Usar otro hechizo" de la pestaña Roles.
- [ ] `/rolebind set potion item:<id>` y G11 usa la poción.
- [ ] Probar los binds con "lanzar al pulsar la tecla" activado y desactivado (Opciones → Combate).

Combate y eventos
- [ ] `/rolebind apply` en combate avisa de que espera, y aplica al salir de combate sin errores.
- [ ] Aprender un hechizo en el instructor rellena su rol sin `/reload`.
- [ ] Cambiar un talento (p. ej. Blade Flurry) o de especialización actualiza los binds.
- [ ] `/rolebind off` devuelve todas las teclas a sus binds originales (la rueda vuelve a hacer zoom); `on` los recupera.
- [ ] Tras `/reload` y tras cerrar sesión, los ajustes (`set`, `mouse`, `off`) se conservan.

Ventana
- [ ] `/rolebind` abre la ventana sin errores; Esc y la X la cierran; se puede mover arrastrando.
- [ ] Con el cliente en español los textos salen en español; con otro idioma, en inglés.
- [ ] El fondo es opaco, los bordes de un píxel se ven nítidos y ningún texto se sale de su caja (anota lo que se corte).
- [ ] Las cinco pestañas cambian de página, la activa queda subrayada y ninguna deja restos de otra.
- [ ] Teclado: cada tecla asignada muestra el icono; borde verde, rojo con `!` o gris según el estado.
- [ ] Pulsar una tecla la deja con borde dorado y el panel de la derecha muestra su rol, hechizo y descripción.
- [ ] Con una tecla seleccionada, pulsar un rol de la paleta la asigna y el bind funciona al momento (fuera de combate).
- [ ] Pulsar un rol sin tecla seleccionada selecciona la tecla donde está (cambiando a la pestaña Ratón si toca); si no está asignado en esa capa, lo avisa.
- [ ] Un segundo clic en la tecla seleccionada la deselecciona.
- [ ] Roles: cada fila enseña a la derecha la tecla o el botón del rol.
- [ ] Arrastrar un rol sobre una tecla la asigna.
- [ ] "Quitar" y el clic derecho quitan la asignación y la tecla recupera su bind original.
- [ ] "Objetivo" pasa por normal, yo y foco; con foco, el bind lanza sobre el foco y la tecla muestra `@`.
- [ ] Capa Shift: asignar un rol a una tecla y a un botón del ratón, y comprobar `Shift+tecla` y `Shift+botón`.
- [ ] El botón "Teclado: …" cambia el dibujo entre las tres distribuciones, las teclas con rol siguen marcadas, el visor no se descoloca y la elección se conserva tras `/reload`.
- [ ] Calibrar teclas: pulsar `Ñ` en el esquema y luego la tecla física; la tecla deja de estar oscura y se puede asignar. Anota qué nombre le da WoW (`/dump RoleBindDB.calibration`).
- [ ] Mientras se calibra, Esc cancela sin cerrar la ventana; cambiar de pestaña también cancela.
- [ ] Ratón: la silueta se ve lisa (sin rayas), las líneas llegan a su etiqueta sin cruzarse y los marcadores cambian de color con el estado.
- [ ] Ratón: el botón de arriba a la derecha cambia de perfil y actualiza etiquetas, líneas y el texto de G HUB.
- [ ] Asignar con la ventana abierta en combate: no da error y se aplica al salir.
- [ ] Roles: la lista muestra los 25 roles; al pulsar uno cambia el panel de la derecha.
- [ ] Roles: pulsar un icono de "Usar otro hechizo" cambia el rol, aparece `*` y la tecla lanza el hechizo nuevo.
- [ ] Roles: con el libro de hechizos abierto encima de la ventana, arrastrar un hechizo a la caja lo asigna. Si el libro queda tapado, anótalo.
- [ ] Roles: arrastrar una poción de las bolsas al rol Poción y una montura al rol Montura; la tecla las usa y la lista muestra el nombre del objeto.
- [ ] Roles: "Volver al valor de la clase" quita el `*` y recupera el hechizo anterior.
- [ ] Roles: la caja de macro enseña el texto generado del rol seleccionado y cambia al pulsar otro rol.
- [ ] Roles: editar la macro y pulsar "Guardar macro" hace que la tecla ejecute ese texto; aparece `*` y la etiqueta pasa a "tuya".
- [ ] Macro con dos `/cast` (p. ej. Riposte y Sinister Strike): la tecla lanza el primero cuando se puede y el segundo si no; el visor cambia de icono.
- [ ] Con el cursor en la caja de macro, Esc lo saca y entrar en combate también.
- [ ] Compartir: Exportar llena la caja con una línea que empieza por `RoleBind1` y se puede copiar con Ctrl+C (Cmd+C en macOS).
- [ ] La línea exportada está completa: termina en la última entrada de la plantilla (por defecto, `interrupt@focus=m:SHIFT-WHEEL_UP`).
- [ ] Importar: cambiar una tecla, pegar la línea copiada y pulsar Importar devuelve la plantilla anterior.
- [ ] Importar con texto roto (borra el `RoleBind1` inicial): mensaje de error y la plantilla no cambia.
- [ ] Con el cursor en la caja de texto, Esc lo saca; al entrar en combate la caja pierde el foco y las teclas vuelven a funcionar.

Resto de clases (una vez por clase que tengas)
- [ ] Al entrar no hay errores de Lua y `/rolebind list` resuelve los hechizos que el personaje tiene.
- [ ] Ningún rol sale `empty` teniendo el hechizo aprendido. Si pasa, anota el rol: el ID de la tabla puede no ser el bueno.
- [ ] Los binds con `@player` curan o protegen al propio personaje con un enemigo seleccionado (sacerdote, chamán, druida).
- [ ] Hechizos con `:` o `'` en el nombre (Power Word: Shield, Hunter's Mark, Nature's Grasp) se lanzan.
- [ ] Guerrero, cazador y brujo: los `/dump` del apartado 6 de [docs/research-phase4.md](research-phase4.md) para Slam, Trueshot Aura y Conflagrate.

Actitudes y formas (guerrero y druida)
- [ ] `/dump GetNumShapeshiftForms(), GetShapeshiftFormInfo(1)` devuelve el número de actitudes o formas y, como cuarto valor, un ID de hechizo.
- [ ] Nada más entrar y tras `/reload`, sin tocar nada, `/rolebind list` ya muestra esos pares. Si no, anota si `/rolebind apply` lo arregla.
- [ ] `/rolebind list` muestra dos o más hechizos separados por `/` en los roles que cambian (p. ej. `interrupt` del guerrero: Pummel / Shield Bash).
- [ ] Guerrero: la tecla de `interrupt` lanza Pummel en actitud rabiosa y, con escudo, Shield Bash en las otras dos; la de `aoe`, Whirlwind o Cleave.
- [ ] Druida: el botón de pulgar trasero lanza Wrath sin forma, Claw en felino y Maul en oso. Si lanza el de otra forma, anota qué forma y qué hechizo.
- [ ] Druida: tras aprender una forma nueva (o Dire Bear Form), los binds se actualizan sin `/reload`.
- [ ] `Shift+rueda arriba` con foco en actitud rabiosa lanza Pummel sobre el foco.

Sigilo (pícaro y druida)
- [ ] Pícaro: la tecla `Q` entra en sigilo y, ya en sigilo, lanza Cheap Shot (Ambush si llevas daga).
- [ ] Pícaro: la tecla `2` lanza Garrote en sigilo y Rupture fuera; la rueda abajo, Cheap Shot en sigilo y Kidney Shot fuera.
- [ ] Druida: la tecla `Q` pasa a felino, luego acecha y, acechando, lanza Ravage. La rueda abajo lanza Pounce solo acechando.
- [ ] Tras Vanish la condición de sigilo también se cumple (o anota que no).

Visor en pantalla
- [ ] Al entrar aparece el visor con un icono por tecla asignada, sin errores de Lua.
- [ ] El teclado sale a la izquierda y el ratón a la derecha; los dos grupos no se solapan y las etiquetas de tecla se leen.
- [ ] Las teclas de movimiento (W, A, S, D si no las has cambiado) salen como casillas vacías y tenues en su sitio del teclado, se distinguen bien del fondo sin molestar, y "Teclas de movimiento" (pestaña General) las quita y las pone.
- [ ] Tras entrar al juego desde cero (no con `/reload`) las casillas de movimiento ya están, sin tocar nada. Si cambias las teclas de movimiento en el menú del juego, el visor las recoge tras `/reload`.
- [ ] "Orden del visor" (pestaña General) y `/rolebind hud swap` intercambian los grupos, y se conserva tras `/reload`.
- [ ] Al entrar al juego el visor aparece sin tocar nada; si no, anota si `/rolebind hud` dos veces lo trae o si "Recolocar" lo trae.
- [ ] Arrastrando el texto "RoleBind" se mueve, y la posición se conserva tras `/reload`. Los iconos no bloquean los clics en el mundo.
- [ ] Pícaro: al entrar en sigilo cambian los iconos de `Q`, `2` y rueda abajo; al salir, vuelven.
- [ ] Al mantener Shift cambia el icono de la rueda arriba (corte al foco) y aparece el de `Z` (montura); al soltar, vuelve.
- [ ] Al pulsar una tecla de RoleBind (teclado, botón del ratón o rueda), el borde de su icono destella en dorado y se apaga en un instante. Con Shift pulsado destella el mismo icono.
- [ ] Las teclas que antes lanzaban el hechizo directamente (interrupt, defensivos, controles) siguen funcionando igual.
- [ ] Sin energía, el icono del builder sale en gris; al usar un hechizo con reutilización aparece el barrido.
- [ ] En combate: anota si aparece en el chat "overlay update failed" y qué texto trae.
- [ ] `/rolebind hud` y "Visor en pantalla" (pestaña General) lo ocultan y lo muestran; `/rolebind off` también lo oculta.

Combate
- [ ] `/reload` en combate: sale el aviso en el chat, el visor aparece en gris con "waiting for combat to end" y, al salir de combate, las teclas funcionan y el visor vuelve al color. Anota si las teclas funcionaban ya antes de salir de combate.
- [ ] Con la ventana abierta, entrar en combate muestra el aviso rojo en la cabecera y salir lo quita.

Huecos libres
- [ ] La paleta de la ventana tiene un cuarto grupo "Huecos libres" con seis roles, y la pestaña Roles los lista al final.
- [ ] Con una plantilla guardada de antes, los huecos aparecen solos y, si no la habías cambiado a mano, builder y finisher se intercambian en el pulgar y Libre 1 pasa a la `F` (utility al `4`).
- [ ] Sacerdote, mago y brujo: con un enemigo seleccionado y varita equipada, la tecla `Z` dispara la varita y, machacándola, no la corta; sin enemigo seleccionado lanza lo que tenía antes ese hueco (Fortitude, Arcane Intellect, Create Healthstone). Anota si el icono del visor es el de la varita y si sale en gris sin varita.
- [ ] Racial recolocada: en un personaje cuya clase ya llena el rol de su racial (p. ej. paladín no-muerto con Lay on Hands), la racial aparece en la primera tecla vacía según el criterio del [manual](manual.es.md) (en ese paladín, la rueda arriba lanza Will of the Forsaken) y esa tecla deja de salir en rojo.
- [ ] Pícaro: la tecla `F` lanza Shank; el `4` lanza Sap en sigilo y Expose Armor fuera, y el icono del visor cambia. Las de los huecos cuya habilidad no tengas siguen haciendo lo del juego.
- [ ] Arrastrar un hechizo del libro a un hueco libre lo cambia y la tecla lo lanza.
- [ ] Paladín: el rol Montura muestra el Warhorse o el Charger sin arrastrar nada.

General y minimapa
- [ ] "Rueda del ratón" en Invertida: girar la rueda hacia arriba lanza lo asignado a "rueda arriba" (corte) y hacia abajo lo de "rueda abajo"; se conserva tras `/reload`.
- [ ] El botón del minimapa es redondo, con borde y el icono de una llave, igual que los de otros addons.
- [ ] `/rolebind debug` escribe tres líneas de estado y "no internal errors this session".
- [ ] La X de la ventana la cierra.
- [ ] Clic izquierdo abre y cierra la ventana; clic derecho muestra y oculta el visor; arrastrarlo lo mueve alrededor del minimapa y la posición se conserva tras `/reload`.
- [ ] Pestaña General: cada botón cambia su ajuste al momento y muestra el valor actual.
- [ ] "Botón del minimapa" lo oculta y lo muestra, y se conserva tras `/reload`.
- [ ] "Plantilla de teclas" no hace nada con un solo clic; con el segundo devuelve la plantilla por defecto. Cambiar de pestaña entre los dos clics lo cancela.

Macros generadas
- [ ] Pícaro con Riposte: tras parar un golpe, el builder lanza Riposte; el resto del tiempo, Sinister Strike.
- [ ] Gouge y Blind dejan de atacar al lanzarse y el control no se rompe solo.
- [ ] Fuera de combate, Evasion no sale; sin enemigo seleccionado, Adrenaline Rush y Blood Fury no salen. En ambos casos el icono del visor queda en gris y pasa a color cuando la condición se cumple.
- [ ] Pícaro, tecla de pánico: en combate lanza Vanish; fuera de combate entra en Stealth; ya en sigilo no hace nada. El icono del visor cambia entre Vanish y Stealth.
- [ ] Con el cursor sobre otro enemigo, Kick le corta a ese sin cambiar de objetivo; con "Cursor primero" apagado, va al objetivo.
- [ ] Guerrero: `interrupt` desde batalla y sin escudo cambia a actitud rabiosa y a la segunda pulsación lanza Pummel. `opener` hace Charge fuera de combate e Intercept dentro.
- [ ] Dos `/cast` seguidos: en un hueco libre del pícaro, guardar la macro `/cast Kidney Shot` y debajo `/cast Sinister Strike`; pulsada sin puntos de combo debe lanzar Sinister Strike. Si no, anótalo: de eso dependen Riposte, Judgement y los golpes del oso.
- [ ] Druida: Healing Touch o Regrowth (pánico) desde felino sale de la forma y cura; el pánico en oso lanza Frenzied Regeneration sin salir; Rejuvenation y Entangling Roots no quitan la forma.
- [ ] Paladín: el builder lanza Judgement y Holy Strike en una pulsación.
- [ ] Cazador y brujo: los hechizos de ataque mandan también a la mascota.
- [ ] Brujo con Felhunter: `interrupt` muestra Spell Lock y corta.
- [ ] Sin objetivo y con un enemigo cerca, el botón del builder lo selecciona y lanza el hechizo.
- [ ] Con un objetivo amistoso, el builder cambia a un enemigo; con un enemigo vivo ya seleccionado, no cambia de objetivo.
- [ ] Sin energía (o ira), el builder empieza el autoataque.
- [ ] Pícaro en sigilo: el builder no empieza el autoataque por sí solo.

Armas (pícaro y guerrero)
- [ ] Roles: el botón de debajo de la lista dice `automático (sí)` o `automático (no)` según lo que lleves. Si dice `sin detectar`, anótalo.
- [ ] Pícaro con daga en la mano principal: `Q` en sigilo lanza Ambush; con otra arma, Cheap Shot. Al cambiar de arma fuera de combate se actualiza solo.
- [ ] Guerrero sin escudo: `interrupt` solo muestra Pummel y `defensive_major` sale en rojo con el motivo "Necesita: Escudo equipado".
- [ ] Forzar el botón a sí o a no cambia los binds, y se conserva tras `/reload`.

Otros
- [ ] `/rolebind mouse generic5` deja sin tecla los roles de los botones que dependen de G HUB.
