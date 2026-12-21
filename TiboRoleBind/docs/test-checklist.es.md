# TiboRoleBind: checklist de pruebas en el juego

Activa los errores de Lua antes de empezar: `/console scriptErrors 1`.

Carga
- [ ] El addon aparece en la lista y no sale como "obsoleto".
- [ ] Al entrar no hay errores de Lua y aparece el aviso "roles without a bind: …".
- [ ] `/dump C_SpellBook.IsSpellKnown(1766)` (pícaro) o `(853)` (paladín) devuelve `true`/`false`, no un error.

Listado
- [ ] `/trb list` muestra 26 líneas con los nombres de hechizo **en el idioma del cliente**.
- [ ] Los hechizos que el personaje aún no tiene salen como `empty`.
- [ ] Con un hechizo de varios rangos aprendidos (p. ej. Kick rango 2), el rol sigue resuelto.

Binds
- [ ] Los botones de pulgar lanzan el builder (detrás) y el finisher (delante), y la tecla `2` el dot, aunque la barra de acción tenga otra cosa.
- [ ] Rueda arriba/abajo y clic de rueda lanzan su rol.
- [ ] F7–F12 (desde G HUB) lanzan su rol; F7 (detrás de la rueda) y F12 no tienen rol hasta que se lo pongas.
- [ ] Paladín: clic de rueda lanza Flash of Light sobre ti con un enemigo seleccionado.
- [ ] `Shift+rueda` arriba y abajo acerca y aleja la cámara (roles "Zoom +" y "Zoom -", con icono de catalejo en el visor al mantener Shift; anota si el icono sale en blanco). Tras actualizar, el sentido es el de tus atajos propios si los tenías; con "Dejar la rueda para el zoom" la rueda sola vuelve a hacerlo.
- [ ] Con una plantilla guardada de antes, el corte al foco pasa solo de `Shift+rueda arriba` a `Ctrl+rueda arriba`.
- [ ] `Ctrl+rueda arriba` lanza el interrupt sobre el foco (`/focus` antes). Si `/focus` no existe en Forever, anótalo.
- [ ] Raciales: en un personaje cuya clase no tenga hechizo para el rol de su racial (p. ej. orco pícaro sin Adrenaline Rush: Blood Fury en CD ofensivo), el rol muestra la racial y la tecla la lanza. Si la clase ya lo tiene, gana el de la clase.
- [ ] La racial aparece entre los iconos de "Usar otro hechizo" de la pestaña Roles.
- [ ] `/trb set potion item:<id>` y G11 usa la poción.
- [ ] Probar los binds con "lanzar al pulsar la tecla" activado y desactivado (Opciones → Combate).

Combate y eventos
- [ ] `/trb apply` en combate avisa de que espera, y aplica al salir de combate sin errores.
- [ ] Aprender un hechizo en el instructor rellena su rol sin `/reload`.
- [ ] Cambiar un talento (p. ej. Blade Flurry) o de especialización actualiza los binds.
- [ ] `/trb off` devuelve todas las teclas a sus binds originales (la rueda vuelve a hacer zoom); `on` los recupera.
- [ ] Tras `/reload` y tras cerrar sesión, los ajustes (`set`, `mouse`, `off`) se conservan.

Ventana
- [ ] `/trb` abre la ventana sin errores; Esc y la X la cierran; se puede mover arrastrando.
- [ ] Tamaño: arrastrar el agarre de la esquina inferior derecha agranda la ventana a lo ancho y a lo alto (no baja de su tamaño por defecto) sin error de Lua; en cada pestaña, el panel de la tecla, la paleta, la tarjeta de Roles y las de Compartir siguen el borde, en Aspecto y General las tarjetas de ajustes se reparten el ancho en dos columnas y los paneles de ayuda (y la tarjeta de atajos del juego de General) llegan al borde derecho, alineados con ellas, y crecen a lo alto, y el teclado y el ratón no se mueven ni se cortan. Tras cerrar y `/trb`, y tras `/reload`, vuelve con ese tamaño; doble clic en el agarre la devuelve al de por defecto. Lo mismo en la bienvenida (`/trb welcome`): sus textos siguen el ancho, y con o sin el bloque de la rueda nunca queda más baja que él; y en `/trb check`, que también puede hacerse más pequeña.
- [ ] Con el cliente en español los textos salen en español; con otro idioma, en inglés.
- [ ] El fondo es opaco, los bordes de un píxel se ven nítidos y ningún texto se sale de su caja (anota lo que se corte).
- [ ] Aspecto nuevo (solo comprobado fuera del juego): la ventana abre sin error de Lua; la cabecera lleva el icono de la llave y la línea dorada, la sombra queda fuera de la ventana y no la oscurece; los textos con tamaño propio (título, nombre de tecla en el panel) se ven.
- [ ] Listas desplegables (teclado, ratón, objetivo, rango, árbol de talentos, equipo, aviso de tecla): se abren sobre la ventana, eligen al primer clic, y se cierran al pulsar fuera, al cambiar de pestaña y con Esc.
- [ ] Interruptores de General y Aspecto: cambian al primer clic; al pasar el ratón por una fila salen el tooltip y la ayuda en el panel del pie. En Aspecto, la muestra del visor cambia al mover separación, opacidad y tamaño del nombre y al cambiar un color; en Compartir, la lista de roles y teclas coincide con el teclado.
- [ ] Teclas: el nombre se lee sobre el icono (contorno), el borde y el frente llevan el color del grupo del rol, la tecla elegida se ve dorada y la que está bajo el ratón se aclara. Las fichas sin tecla en la capa salen en gris.
- [ ] Cabecera: el interruptor "Teclas" enciende y apaga las teclas del personaje igual que el de General; la ventana aparece con un fundido corto y nunca se queda invisible. La bienvenida elige teclado y ratón en listas.
- [ ] Roles: un clic en la cabecera de un grupo lo abre y cierra el anterior; "Elegir qué lanza..." abre el grupo del rol.
- [ ] Visor: sombra bajo cada casilla, nombre de los modificadores centrado, y el destello al pulsar tiñe un momento el icono.
- [ ] Las cinco pestañas cambian de página, la activa queda subrayada y ninguna deja restos de otra.
- [ ] Teclado: cada tecla asignada muestra el icono; borde verde, rojo con `!` o gris según el estado.
- [ ] Pulsar una tecla la deja con borde dorado y el panel de la derecha muestra su rol, hechizo y descripción.
- [ ] Con una tecla seleccionada, pulsar un rol de la paleta la asigna y el bind funciona al momento (fuera de combate).
- [ ] Pulsar un rol sin tecla seleccionada selecciona la tecla donde está (cambiando a la pestaña Ratón si toca); si no está asignado en esa capa, lo avisa.
- [ ] Un segundo clic en la tecla seleccionada la deselecciona.
- [ ] Roles: cada fila enseña a la derecha la tecla o el botón del rol.
- [ ] Arrastrar un rol sobre una tecla la asigna.
- [ ] "Quitar" y el clic derecho quitan la asignación y la tecla recupera su bind original.
- [ ] "Objetivo" pasa por normal, yo, foco y bajo el cursor; con foco, el bind lanza sobre el foco y la tecla muestra `@`.
- [ ] Cazador de nivel bajo: el visor no enseña aspectos que aún no has aprendido; `/trb check` dice `known above your level: none`.
- [ ] Pícaro orco o trol: la racial está en una tecla que ningún hechizo de pícaro ocupa, y al aprender Adrenaline Rush no cambia de sitio.
- [ ] Doble especialización (nivel 40): `/trb check` dice "talent set 1 of 2"; tras cambiar de especialización dice "2 of 2" y "saved 2".
- [ ] Con un árbol elegido a mano y un hechizo elegido en un rol, al cambiar a la otra especialización el árbol vuelve a automático y el rol a su hechizo de clase; al volver, reaparecen los dos. Las teclas y los huecos libres no cambian.
- [ ] Paladín: en la tecla de Consagración, "Rango" pasa por el más alto, 1, 2... y vuelve; con rango 2 la tecla lanza el rango 2 (mira el coste de maná) y el visor muestra `R2`.
- [ ] Con el cliente en español, la macro usa "Rango" (el texto que da el juego) y funciona.
- [ ] Con un rango elegido, al subir de nivel y aprender un rango nuevo la tecla sigue en el rango elegido.
- [ ] Con "bajo el cursor", la tecla lanza sobre la unidad (o el marco de grupo) bajo el ratón y sin nadie debajo no hace nada.
- [ ] Capa Shift: asignar un rol a una tecla y a un botón del ratón, y comprobar `Shift+tecla` y `Shift+botón`.
- [ ] El botón "Teclado: …" cambia el dibujo entre las tres distribuciones, las teclas con rol siguen marcadas, el visor no se descoloca y la elección se conserva tras `/reload`.
- [ ] General → "Calibración de teclas" abre la pestaña Teclado en modo calibración, con el texto de ayuda y el botón "Terminar calibración". Pulsar `Ñ` en el esquema y luego la tecla física; la tecla deja de estar oscura y se puede asignar. Anota qué nombre le da WoW (`/dump TiboRoleBindDB.calibration`).
- [ ] Mientras se calibra, Esc cancela sin cerrar la ventana; cambiar de pestaña también cancela.
- [ ] Ratón: la silueta se ve lisa (sin rayas), las líneas llegan a su etiqueta sin cruzarse y los marcadores cambian de color con el estado.
- [ ] Ratón: el botón de arriba a la derecha cambia de perfil y actualiza etiquetas, líneas y el texto de G HUB.
- [ ] Asignar con la ventana abierta en combate: no da error y se aplica al salir.
- [ ] Roles: la lista muestra los 34 roles (36 en cazador y brujo) sin salirse de la ventana y se leen bien; al pulsar uno cambia el panel de la derecha.
- [ ] Roles: pulsar un icono de "Usar otro hechizo" cambia el rol, aparece `*` y la tecla lanza el hechizo nuevo.
- [ ] Roles: con el libro de hechizos abierto encima de la ventana, arrastrar un hechizo a la caja lo asigna. Si el libro queda tapado, anótalo.
- [ ] Roles: arrastrar una poción de las bolsas al rol Poción y una montura al rol Montura; la tecla las usa y la lista muestra el nombre del objeto.
- [ ] Roles: "Volver al valor de la clase" quita el `*` y recupera el hechizo anterior.
- [ ] Roles: la caja de macro enseña el texto generado del rol seleccionado y cambia al pulsar otro rol.
- [ ] Roles: editar la macro y pulsar "Guardar macro" hace que la tecla ejecute ese texto; aparece `*` y la etiqueta pasa a "tuya".
- [ ] Macro con dos `/cast` (p. ej. Riposte y Sinister Strike): la tecla lanza el primero cuando se puede y el segundo si no; el visor cambia de icono.
- [ ] Con el cursor en la caja de macro, Esc lo saca y entrar en combate también.
- [ ] Compartir: Exportar llena la caja con una línea que empieza por `TiboRoleBind1` y se puede copiar con Ctrl+C (Cmd+C en macOS).
- [ ] La línea exportada está completa: termina en la última entrada de la plantilla (por defecto, `interrupt@focus=m:CTRL-WHEEL_UP`).
- [ ] Importar: cambiar una tecla, pegar la línea copiada y pulsar Importar devuelve la plantilla anterior.
- [ ] Importar con texto roto (borra el `TiboRoleBind1` inicial): mensaje de error y la plantilla no cambia.
- [ ] Con el cursor en la caja de texto, Esc lo saca; al entrar en combate la caja pierde el foco y las teclas vuelven a funcionar.

Resto de clases (una vez por clase que tengas)
- [ ] Al entrar no hay errores de Lua y `/trb list` resuelve los hechizos que el personaje tiene.
- [ ] Ningún rol sale `empty` teniendo el hechizo aprendido. Si pasa, anota el rol: el ID de la tabla puede no ser el bueno.
- [ ] Los binds con `@player` curan o protegen al propio personaje con un enemigo seleccionado (sacerdote, chamán, druida).
- [ ] Hechizos con `:` o `'` en el nombre (Power Word: Shield, Hunter's Mark, Nature's Grasp) se lanzan.
- [ ] Guerrero, cazador y brujo: los `/dump` del apartado 6 de [docs/research-phase4.md](research-phase4.md) para Slam, Trueshot Aura y Conflagrate.

Actitudes y formas (guerrero y druida)
- [ ] `/dump GetNumShapeshiftForms(), GetShapeshiftFormInfo(1)` devuelve el número de actitudes o formas y, como cuarto valor, un ID de hechizo.
- [ ] Nada más entrar y tras `/reload`, sin tocar nada, `/trb list` ya muestra esos pares. Si no, anota si `/trb apply` lo arregla.
- [ ] `/trb list` muestra dos o más hechizos separados por `/` en los roles que cambian (p. ej. `interrupt` del guerrero: Pummel / Shield Bash).
- [ ] Guerrero: la tecla de `interrupt` lanza Pummel en actitud rabiosa y, con escudo, Shield Bash en las otras dos; la de `aoe`, Whirlwind o Cleave.
- [ ] Druida: el botón de pulgar trasero lanza Wrath sin forma, Claw en felino y Maul en oso. Si lanza el de otra forma, anota qué forma y qué hechizo.
- [ ] Druida: tras aprender una forma nueva (o Dire Bear Form), los binds se actualizan sin `/reload`.
- [ ] `Ctrl+rueda arriba` con foco en actitud rabiosa lanza Pummel sobre el foco.

Sigilo (pícaro y druida)
- [ ] Pícaro: la tecla `Q` entra en sigilo y, ya en sigilo, lanza Cheap Shot (Ambush si llevas daga).
- [ ] Pícaro: la tecla `2` lanza Rupture; la rueda abajo, Cheap Shot en sigilo y Kidney Shot fuera.
- [ ] Pícaro: la `G` lanza Premeditation (comprobar si Forever la deja lanzar fuera de sigilo); la `V` lanza Pick Pocket en sigilo y Preparation solo en combate y fuera de sigilo.
- [ ] Pícaro, tecla de Ghostly Strike (Libre 2): en sigilo lanza Garrote; fuera, Ghostly Strike sin aviso de sigilo, y pulsada otra vez antes de 7 s, Garrote sin sigilo; pasados 7 s sin pulsarla vuelve a Ghostly Strike. Sin el talento, Garrote en sigilo y Riposte fuera.
- [ ] Druida: la tecla `Q` pasa a felino, luego acecha y, acechando, lanza Ravage. La rueda abajo lanza Pounce solo acechando.
- [ ] Tras Vanish la condición de sigilo también se cumple (o anota que no).

Visor en pantalla
- [ ] Al entrar aparece el visor con un icono por tecla asignada, sin errores de Lua.
- [ ] El teclado sale a la izquierda y el ratón a la derecha; los dos grupos no se solapan y las etiquetas de tecla se leen.
- [ ] Las teclas de movimiento (W, A, S, D si no las has cambiado) salen como casillas vacías y tenues en su sitio del teclado, se distinguen bien del fondo sin molestar, y "Teclas de movimiento" (pestaña General) las quita y las pone.
- [ ] Tras entrar al juego desde cero (no con `/reload`) las casillas de movimiento ya están, sin tocar nada. Si cambias las teclas de movimiento en el menú del juego, el visor las recoge tras `/reload`.
- [ ] "Orden del visor" (pestaña Aspecto) y `/trb hud swap` intercambian los grupos, y se conserva tras `/reload`.
- [ ] Al entrar al juego el visor aparece sin tocar nada; si no, anota si `/trb hud` dos veces lo trae o si "Recolocar" lo trae.
- [ ] Arrastrando el texto "TiboRoleBind" se mueve, y la posición se conserva tras `/reload`. Los iconos no bloquean los clics en el mundo.
- [ ] Pícaro: al entrar en sigilo cambian los iconos de `Q`, `2` y rueda abajo; al salir, vuelven.
- [ ] Al mantener Shift cambia el icono de la rueda arriba (corte al foco) y aparece el de `Z` (montura); al soltar, vuelve.
- [ ] Al pulsar una tecla de TiboRoleBind (teclado, botón del ratón o rueda), el borde de su icono destella en dorado y se apaga en un instante. Con Shift pulsado destella el mismo icono.
- [ ] Las teclas que antes lanzaban el hechizo directamente (interrupt, defensivos, controles) siguen funcionando igual.
- [ ] Sin energía, el icono del builder se tiñe de azul (en gris si no se puede lanzar por otro motivo); al usar un hechizo con reutilización aparece el barrido.
- [ ] En combate: anota si aparece en el chat "overlay update failed" y qué texto trae.
- [ ] `/trb hud` y "Visor en pantalla" (pestaña Aspecto) lo ocultan y lo muestran; `/trb off` también lo oculta.

Combate
- [ ] `/reload` en combate: sale el aviso en el chat (solo con "Mensajes en el chat" visible), el visor aparece en gris con "waiting for combat to end" y, al salir de combate, las teclas funcionan y el visor vuelve al color. Anota si las teclas funcionaban ya antes de salir de combate.
- [ ] Con la ventana abierta, entrar en combate muestra el aviso rojo en la cabecera y salir lo quita.

Huecos libres
- [ ] La paleta de la ventana tiene un cuarto grupo "Huecos libres" con seis roles, y la pestaña Roles los lista al final.
- [ ] Con una plantilla guardada de antes, los huecos aparecen solos y, si no la habías cambiado a mano, builder y finisher se intercambian en el pulgar y Libre 1 pasa a la `F` (utility al `4`).
- [ ] Sacerdote, mago y brujo: con un enemigo seleccionado y varita equipada, la tecla `Z` dispara la varita y, machacándola, no la corta; sin enemigo seleccionado lanza lo que tenía antes ese hueco (Fortitude, Arcane Intellect, Create Healthstone). Anota si el icono del visor es el de la varita y si sale en gris sin varita.
- [ ] Racial recolocada: en un personaje cuya clase ya llena el rol de su racial (p. ej. paladín no-muerto con Lay on Hands), la racial aparece en la primera tecla vacía según el criterio del [manual](manual.es.md) (en ese paladín, la rueda arriba lanza Will of the Forsaken) y esa tecla deja de salir en rojo.
- [ ] Pícaro: la tecla `F` lanza Shank; el `4` lanza Sap en sigilo, entra en sigilo fuera de combate y lanza Expose Armor en combate, y el icono del visor cambia. Las de los huecos cuya habilidad no tengas siguen haciendo lo del juego.
- [ ] Arrastrar un hechizo del libro a un hueco libre lo cambia y la tecla lo lanza.
- [ ] Paladín: el rol Montura muestra el Warhorse o el Charger sin arrastrar nada.

General y minimapa
- [ ] "Rueda del ratón" en Invertida: girar la rueda hacia arriba lanza lo asignado a "rueda arriba" (corte) y hacia abajo lo de "rueda abajo"; se conserva tras `/reload`.
- [ ] El botón del minimapa es redondo, con borde y el icono de una llave, igual que los de otros addons.
- [ ] `/trb debug` escribe tres líneas de estado y "no internal errors this session".
- [ ] `/trb check`: el informe sale ya seleccionado (Ctrl+C lo copia entero), se desplaza con la rueda y la barra hasta su última línea sin salirse de la ventana, escribir en él no lo cambia, y la X y Esc lo cierran.
- [ ] `/trb help` lista los comandos, uno por línea con lo que hacen, en el idioma del cliente; en la línea de `set` se ven las barras (`spell:<id> | item:<id> | none`).
- [ ] La bienvenida (`/trb welcome`) se cierra con su X; "Abrir ajustes" la cierra y abre la ventana.
- [ ] Opciones del juego → AddOns → TiboRoleBind: el botón cierra las opciones y abre la ventana (y la deja abierta si ya lo estaba).
- [ ] El tooltip del botón del minimapa: "TiboRoleBind" en dorado, dos líneas blancas y "Arrastrar: mover" en gris.
- [ ] Roles, en un sacerdote o un druida (cuatro filas de hechizos para elegir), con el cliente en francés o alemán si puedes: la etiqueta de la macro ocupa dos líneas y "Guardar macro" queda dentro de la tarjeta (fuera del juego le quedan unos 8 px).
- [ ] General, tarjeta "Aspecto": el tamaño (se aplica con Intro) cambia el de todas las ventanas Tibo; al cambiar el tema sale el diálogo del juego: "Recargar ahora" recarga la interfaz con el tema nuevo, "Más tarde" o Esc lo dejan para el próximo `/reload`, y volver al tema que había no pregunta nada. Al pasar el ratón por "Tema", las dos líneas de ayuda caben en el panel del pie.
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
- [ ] `/trb mouse generic5` deja sin tecla los roles de los botones que dependen de G HUB.

Bienvenida
- [ ] En una cuenta sin datos de TiboRoleBind (o tras borrar `TiboRoleBindDB.welcomed` con `/run TiboRoleBindDB.welcomed=nil` y `/reload`) aparece el panel al entrar, centrado, con los textos sin cortar.
- [ ] Los botones de teclado y ratón cambian el perfil; "Dejar la rueda para el zoom" devuelve el zoom a la rueda y deja Corte y Aturdir sin tecla.
- [ ] Su X, "Abrir ajustes" (abajo a la derecha) y Esc lo cierran y no vuelve a salir tras `/reload`. `/trb welcome` lo reabre.

Teclas por personaje y deshacer
- [ ] "Cambios para: Este personaje": cambia una tecla; aparece la barra azul, el bind funciona, y otro personaje de la cuenta sigue con la tecla de la cuenta.
- [ ] El panel de la derecha dice "Cambiada en este personaje. Cuenta: …" y "Usar la tecla de la cuenta" la devuelve.
- [ ] "Descartar diferencias (n)" pide segundo clic y las quita todas.
- [ ] Con una diferencia en una tecla, editar esa tecla en "todos los personajes" enseña el aviso y no cambia este personaje.
- [ ] Compartir: tras importar o restablecer, "Deshacer último cambio de teclas" vuelve atrás, y pulsado otra vez, adelante. Se conserva tras `/reload`.
- [ ] Exportar con diferencias de personaje e importar esa línea en otro personaje da las mismas teclas.
- [ ] "En el juego: …" aparece al seleccionar una tecla que tenga atajo propio (rueda arriba: zoom) y el nombre sale en el idioma del cliente. Anota si sale el nombre interno en mayúsculas (p. ej. `CAMERAZOOMIN`).

Árbol de talentos
- [ ] Con Hekili Forever encendido, el botón dice "automático (Fuego)" o tu rama, la misma que marca `/hekili spec`. Si con Hekili dice "sin detectar", pega la línea "Hekili tree" de `/trb check`.
- [ ] Con Hekili apagado en General (o sin Hekili), en cualquier clase, nada más entrar y sin tocar los talentos: el botón dice "automático" con el árbol en el que tienes más puntos. Si nombra otro, o dice "sin detectar" con puntos gastados, pega la línea "talent tabs" de `/trb check` (los puntos de cada pestaña, en el orden en que se emparejan con los árboles).
- [ ] El orden Arcano / Fuego / Escarcha (Sagrado / Protección / Reprensión) coincide con el de la ventana de talentos.
- [ ] Mago: forzando Fuego el generador pasa a Fireball; en automático con Arcane Blast aprendido es Arcane Blast; si no, Frostbolt.
- [ ] Paladín: forzando Protección el `3` lanza Seal of Fury (si lo conoces).
- [ ] Guerrero: `T` lanza Heroic Strike y `Shift+T` Cleave; `X` Slam; `Shift+R` Sweeping Strikes; `Shift+F` Demoralizing Shout; `Shift+2` Thunder Clap; `Shift+1` Recklessness en rabiosa y Retaliation en batalla; `Shift+C` / `Shift+V` / `Shift+X` cambian a batalla / defensiva / rabiosa.
- [ ] Capa Shift de las demás clases: cada tecla de la tabla del manual ("Huecos libres") lanza lo que dice. Cazador: `Shift+C` llama a la mascota y `Shift+V` la revive.
- [ ] Sacerdote: la `G` lanza Penance y `Shift+X` Shadowform. Chamán de Mejora: la `G` lanza Lightning Bolt.
- [ ] General, "Hechizos encadenados: Apagado": en el paladín la tecla del generador lanza solo Holy Strike, el remate es Judgement, la `1` Swift Judgement y `Shift+T` Hammer of Wrath. Al volver a encender, todo como antes.
- [ ] Paladín con Holy Shield y escudo, "Hechizos encadenados: Apagado": el botón G10 lanza Holy Shield y `Shift+T` Hammer of Wrath.
- [ ] Pícaro, General → "Pick Pocket primero: Encendido", en sigilo con un PNJ enemigo vivo de objetivo, por detrás: la `Q` lanza Pick Pocket y después Cheap Shot (Ambush con daga) en la misma pulsación (visto en juego el 2026-12-14, con Cheap Shot y con Ambush); igual la rueda abajo (Cheap Shot) y la tecla de Ghostly Strike (Garrote). Probar con "Hechizos encadenados" encendido y apagado. Mirar si salta la ventana de botín (con botín automático no debería). La macro se ve en la pestaña Roles. Ajusta: el comentario sobre Pick Pocket en `TiboRoleBind/ClassData/Rogue.lua`.
- [ ] Lo mismo, en sigilo, con las teclas de golpe directo: el botón de pulgar trasero (el generador: Hemorrhage, Mutilate, Sinister Strike o Backstab), la `F` (Shank) y la `T` (Death Mark) lanzan Pick Pocket y después su golpe en la misma pulsación, con "Hechizos encadenados" encendido y apagado. Fuera de sigilo lanzan solo su golpe, sin ningún error de Pick Pocket. Los remates, Gouge, Blind, Sap, Kidney Shot y Ghostly Strike fuera de sigilo no lanzan nunca Pick Pocket.
- [ ] Sobre una bestia (no tiene bolsillos): visto en juego (2026-12-14) que Pick Pocket falla con "No pockets to pick" y Ambush sale igual en la misma pulsación. Falta probar desde sigilo con el botón del generador sobre una bestia, y cualquier tecla sobre un PNJ ya robado: ¿sale el golpe en esa misma pulsación? Si no sale, decirlo: en la bestia hará falta leer el tipo de criatura (`UnitCreatureType`, en el idioma del cliente). Ajusta: el comentario de `TargetIsEnemyNPC` en `TiboRoleBind/Apply.lua`.
- [ ] Fuera de combate, con el ajuste encendido: pasar el objetivo de un PNJ enemigo a un jugador enemigo, a la mascota de un jugador, a un PNJ amistoso, a un PNJ muerto y a nada; la macro de la apertura en la pestaña Roles (cerrar y abrir la ventana tras cada cambio: no se redibuja sola) pierde la línea de Pick Pocket en cada caso y la recupera al volver al PNJ enemigo. `/trb check` dice en la línea "target exists, attackable, dead, player, controlled" lo que el juego responde de cada objetivo. Con el ajuste apagado la macro no cambia nunca.
- [ ] En combate cambiar de objetivo no cambia las teclas (ni avisa en el chat); al salir de combate siguen al objetivo de ese momento. Tras Vanish en combate, la tecla sigue como la dejó el último objetivo fuera de combate.
- [ ] Fuera de combate, con el ajuste encendido, ir seleccionando y soltando PNJ enemigos (Tab y Esc): ¿se nota un tirón al cambiar? Cada cambio entre "admite Pick Pocket" y "no" vuelve a poner todas las teclas. Matar al PNJ de objetivo fuera de combate (por ejemplo con un golpe que no te mete en combate, o mirar cuando muere a manos de otro): ¿la macro pierde la línea de Pick Pocket? Si no la pierde, el juego no avisa con `PLAYER_TARGET_CHANGED` al morir el objetivo (la línea lleva `nodead` y no se lanza, pero conviene saberlo).
- [ ] General, "Ajustes propios": encender "Teclas" no cambia nada al momento; apagar entonces "Hechizos encadenados" cambia las teclas de este personaje y, en otro personaje sin "Teclas" encendido, siguen encadenadas. Al apagar "Teclas", vuelve lo de la cuenta; al encenderlo otra vez, vuelve lo que tenía el personaje.
- [ ] "Ajustes propios", "Visor": cambiar el tamaño o un color del aviso en la pestaña Aspecto solo afecta a este personaje; al apagarlo el visor vuelve al instante al aspecto de la cuenta, colores del aviso incluidos.
- [ ] "Ajustes propios", "Addon": ocultar el botón del minimapa o moverlo solo afecta a este personaje; al apagarlo, el botón vuelve a mostrarse o esconderse y a colocarse donde lo tiene la cuenta, sin `/reload`. Con Hekili Forever, apagar "Hekili Forever" en este personaje deja de marcar sus avisos solo aquí.
- [ ] Con una plantilla guardada de antes, los huecos Libre 7 a 15 aparecen solos en sus teclas de Shift si estaban libres.
- [ ] General → "Segunda capa" en `Cmd`: los huecos Libre 7 a 15 y la montura pasan a Cmd+tecla y lanzan su hechizo (el prefijo `META-` solo tiene una fuente). Comprobar una a una Cmd+`C`, `V`, `X`, `Z`, `T`, `R`, `F`, `1`, `2`, `4`: macOS puede quedarse alguna (copiar, pegar, deshacer). Volver a `Shift` las devuelve. `/trb check` lista `IsMetaKeyDown` e `IsMacClient`. Al mantener Cmd el visor cambia de capa (`MODIFIER_STATE_CHANGED` salta con Cmd). Mirar si el cliente de Mac tiene una opción que convierta Cmd en Ctrl: con ella activa `META-` no llegaría nunca.
- [ ] General → "Teclas vacías: Dejadas al juego": Shift+`M4` vuelve a lanzar el Generador y el visor lo enseña al mantener Shift; una tecla con rol sin hechizo recupera su atajo del juego. "Teclas con el visor: Encendido": ocultar el visor (clic derecho en el minimapa) devuelve todas las teclas al juego y enseñarlo las recupera; en combate el cambio espera al final.
- [ ] `/trb welcome`: caben las cinco notas (visor, segunda capa, solo lo que se ve, atajos tapados, programa del ratón).
- [ ] `/trb welcome`: las tres notas (visor, segunda capa, programa del ratón) caben sin pisar el bloque de la rueda ni "Abrir ajustes", abajo. La pestaña Roles lista los roles en el orden de la paleta.
- [ ] Abalorio en una tecla: tras usarlo, su casilla del visor enseña el barrido de reutilización, también en combate; sin equipar (o si el juego no deja usarlo) sale en gris. Anota si en combate el barrido no aparece o sale un error de TiboRoleBind.
- [ ] Arrastrar a una tecla: un abalorio equipado soltado sobre la `5` del dibujo hace que la `5` lo use (visor con su icono); un hechizo del libro sobre una tecla sin rol (`H`) le da un hueco libre solo en este personaje; con el objeto en el cursor, un clic sobre la tecla hace lo mismo. "Elegir qué lanza..." abre Roles con el rol seleccionado.
- [ ] Reparto nuevo: tras actualizar, Defensa mayor está en el G11, Libre 2 en el G10, Poción en el G9, y los huecos libres en `T`, `G`, `5`, `V`, `X`, `Z` y la capa (Cmd o Shift) como dice el manual; una tecla que hubieras cambiado a mano no se mueve. Pulsar una tecla vacía (o un G sin rol) hace destellar su casilla en el visor.
- [ ] Teclado/Ratón: los huecos libres de la paleta llevan icono y su tooltip dice "Ahora lanza"; esquina dorada en las teclas con rol en otra capa; recuento en los botones de capa; "Deshacer" quita la última tecla asignada y al pulsarlo otra vez la devuelve.
- [ ] Visor: al mantener Ctrl o Alt las teclas sin nada en esa capa salen vacías, y pulsar Shift+`M4`, Alt+`E` o Ctrl+`R` (sin nada asignado) no lanza nada. Una combinación con atajo tuyo del juego (p. ej. Shift+`1`, página de barra) tampoco hace nada y aparece en General → "Atajos del juego tapados". Una tecla cuyo rol no tiene hechizo (casilla vacía) tampoco hace nada, ni su atajo del juego. Ctrl+Shift+tecla no hace nada. Al apagar TiboRoleBind todo vuelve. Anota si aplicar las teclas se nota lento (son unas 600 asignaciones).
- [ ] Visor: hay casillas pequeñas `Shift`, `Ctrl`, `Alt` y, en Mac, `Cmd` en una columna a la izquierda de las letras, aunque ninguna tecla las use. Al mantener Cmd su casilla se enciende (`IsMetaKeyDown`). Al mantener Shift su casilla se enciende en dorado y las teclas pasan a su capa. Cuando Hekili pide un hechizo que solo está en Shift (por ejemplo Sweeping Strikes), el aviso rodea solo la casilla `Shift` y la tecla sigue con su icono normal sin marca; al mantener Shift la tecla enseña el hechizo con el aviso y Shift+tecla lo lanza. En Aspecto, cada botón de "Teclas modificadoras" quita o pone su casilla; con la de Shift oculta no hay aviso hasta mantener Shift.
- [ ] Mago: en Arcano o Fuego la `5` (Libre 2) lanza Arcane Missiles y en Escarcha, Ice Lance; en Escarcha la `T` lanza Cone of Cold.
- [ ] Sacerdote de Sombras: la `1` lanza Inner Focus.
- [ ] Chamán: en Mejora la `F` (Libre 1) pone Rockbiter Weapon; en Elemental o Mejora la `Z` (Libre 6) pone Mana Spring Totem.
- [ ] Brujo de Aflicción: el generador es Shadow Bolt, Wrack sigue en la `G` y la `5` lanza Siphon Life.
- [ ] Druida de Equilibrio: la `4` pasa a Moonkin Form.
- [ ] Gastar un punto de talento que cambie de rama actualiza las teclas sin `/reload`.

Avisos
- [ ] Con General → "Mensajes en el chat" en Visible, al aprender en el instructor un hechizo que ocupa un rol con tecla sale una línea "… ahora lanza …"; en Oculto (por defecto) no sale nada. No sale nada al entrar, tras `/reload`, al cambiar de arma ni al invocar una mascota.

Visor: opciones
- [ ] "Tamaño del visor" y "Opacidad del visor" cambian al momento y el visor no salta de sitio más allá de crecer desde su ancla.
- [ ] "Solo en combate": se oculta fuera de combate y aparece al empezar una pelea; tras `/reload` en combate, aparece.
- [ ] Pestaña Aspecto: los tres deslizadores (tamaño, opacidad, separación) se arrastran, enseñan su valor y el visor cambia al momento; el tamaño no mueve el visor de sitio. Anota si algún deslizador no responde o salta.
- [ ] Pestaña Aspecto: los cuadros de color junto a "Aviso de tecla" y "Destello al pulsar" abren el selector de color del juego, el color se aplica al momento en el visor, Cancelar devuelve el anterior y el clic derecho pone el de por defecto.
- [ ] Pestaña Aspecto → "Separación del aviso": al subirla, los trazos y brillos se alejan del icono; anota con qué valor quedan sobre el borde y no encima del icono, para dejarlo por defecto.
- [ ] Pestaña Aspecto: cada interruptor hace lo que dice (teclas sin hechizo, etiqueta "TiboRoleBind", nombres de tecla y su tamaño, destello al pulsar, números de reutilización, tinte de alcance) y se conserva tras `/reload`.
- [ ] Aspecto del visor: las etiquetas de tecla se leen sobre iconos claros (llevan contorno); un hechizo que no se puede lanzar sale gris y oscuro; una tecla con rol sin hechizo (p. ej. Poción sin objeto) sale como casilla tenue y no como un hueco negro. Anota lo que siga viéndose mal, con captura si puedes.
- [ ] En combate, el barrido de reutilización sigue saliendo en los iconos y no aparece "TiboRoleBind error overlay" en el chat.
- [ ] Con Shift pulsado, una tecla que no tiene nada en la capa de Shift sigue lanzando lo de la capa normal (el visor lo enseña así).
- [ ] Un rol cuyo hechizo aún no has aprendido sale vacío en la pestaña Roles, y se rellena solo al aprenderlo.
- [ ] Con un enemigo seleccionado fuera de alcance, los iconos de los hechizos con alcance se tiñen de rojo y vuelven al acercarte. En combate, anota si el tinte deja de funcionar.

Próximos hechizos
- [ ] `/dump C_Spell.GetSpellLevelLearned(24275)` devuelve 44 en un paladín que aún no tiene Hammer of Wrath (si devuelve 0 o nil, la línea no aparecerá nunca).
- [ ] Paladín por debajo del 44, pestaña Roles, rol Remate: bajo "Ahora lanza" aparece "Nivel 44: Hammer of Wrath".
- [ ] General → "Próximos hechizos" en Oculto: la línea desaparece.
- [ ] Un rol con hechizo o macro propios enseña la nota de elección propia, no el nivel.

Hekili Forever
- [ ] General → "Hekili Forever" dice Encendido con el addon cargado (y "No instalado" sin él).
- [ ] En combate, la tecla del hechizo que Hekili enseña primero en su pantalla principal lleva un anillo azul en el visor, y el anillo cambia cuando cambia la recomendación.
- [ ] Cuando el objetivo lanza algo que se puede cortar, la tecla del corte lleva un anillo rojo; cuando Hekili enseña una defensiva, su tecla lleva uno verde. Anota si alguno no sale.
- [ ] Aspecto → "Aviso de tecla": al pulsar cambia entre trazos en movimiento, brillo del juego, destello y anillo simple, y la tecla recomendada cambia de aspecto al momento. Anota cuál se ve mejor, si alguno tapa el icono o la etiqueta, y si sale "TiboRoleBind error glow".
- [ ] Paladín: cuando Hekili pide Judgement, anota qué teclas se rodean (la que lo lanza solo, o las que lo llevan delante).
- [ ] Si Hekili pide un hechizo de rango alto, el anillo sale igual (se empareja por nombre).
- [ ] En Apagado no sale ningún anillo. Sin errores en combate.
- [ ] Con la pantalla de Hekili oculta (`/hekili` → Displays, o que se desvanezca fuera de combate) y el visor a la vista: en combate el anillo sigue cambiando con lo que Hekili recomendaría, no se queda en el último hechizo. `/trb check` dice en la línea "Hekili" `displays kept 3/3`; si dice `0/3`, otro addon ocupa los 8 huecos de Hekili y el anillo solo sigue a Hekili mientras su pantalla se ve.
- [ ] Las teclas de TiboRoleBind salen en los iconos de Hekili (con la tecla a la vista en sus opciones): la del hechizo recomendado, no la de la barra de acción. Tras cambiar una tecla en la pestaña Teclado, Hekili enseña la nueva en menos de un segundo. En Apagado Hekili vuelve a enseñar las de las barras. `/trb check` dice `buttons 1` en la línea "Hekili".
- [ ] Paladín, pestaña Roles: al poner el árbol en Protección sale en el chat (con "Mensajes en el chat" visible) "Hekili Forever usa ahora también Protección" y `/hekili spec` marca protection como actual. Con Sagrado dice que no tiene nada y Hekili no cambia. Hekili guarda esa elección como tuya para esa rama de talentos: ya no cambia de prioridad solo según tus talentos en ella hasta que elijas otra (`/hekili priority default` se la devuelve, y además pone la rama en la prioridad de Hekili por defecto, fuera de cualquier prioridad propia como las de TiboHekiliPacks).

Atajos tapados, teclados y mascota
- [ ] General → "Atajos del juego tapados por TiboRoleBind" lista las teclas de TiboRoleBind que tenían un atajo tuyo (barra de acción 1 a 5, rueda con el zoom…), con el nombre del atajo en el idioma del juego. Anota si sale el nombre interno (p. ej. `ACTIONBUTTON1`) en vez del traducido.
- [ ] Teclado → la distribución francesa (AZERTY) y la alemana (QWERTZ) se dibujan con las letras en su sitio. Con uno de esos teclados, comprueba que al pulsar una letra se ilumina en el visor la tecla dibujada con esa letra. En AZERTY, "Calibrar teclas" sobre la fila de números: anota qué nombre captura el juego para cada una.
- [ ] Con la plantilla por defecto sin tocar, cambiar el teclado a francés (AZERTY) mueve Apertura a `A` y Libre 6 y Montura a `W`; al volver a un teclado QWERTY regresan a `Q` y `Z`. Con una plantilla ya modificada, cambiar de teclado no mueve nada.
- [ ] Ratón G502 X: el botón de abajo detrás de la rueda aparece en G HUB como G9 (anota el nombre si es otro) y, con F7 asignada, funciona.
- [ ] Cazador o brujo: la pestaña Roles tiene "Mascota ataca" y "Mascota vuelve", y Teclado y Ratón una fila "Mascota". Asignados a una tecla, la mascota ataca a tu objetivo y vuelve a seguirte. Anota si el icono del visor es el de la barra de mascota o una interrogación. En otra clase esos roles no aparecen.
- [ ] Sacerdote en Forma de las Sombras: Pánico, Autocura y Libre 5 (Renew) salen de la forma y curan. Anota si `/cancelform` no quita la forma.
- [ ] En una clase que no sea mago ni paladín, la pestaña Roles tiene el botón "Árbol de talentos" con sus tres árboles y nada tapa la lista ni se sale de la ventana (guerrero: dos botones; cazador y brujo: 27 filas). Al elegir un árbol, el chat confirma el paso a Hekili (con "Mensajes en el chat" visible) y `/hekili spec` lo marca; anota si "automático" detecta el tuyo, con Hekili encendido y apagado.
- [ ] Guerrero sin Sweeping Strikes: Libre 5 lanza Thunder Clap. Cazador sin Strider Kick: Libre 2 lanza Raptor Strike.

Comprobación y atajo propio
- [ ] `/trb check` abre una ventana con el informe, ya seleccionado para copiarlo con Ctrl+C. Pega el informe entero al reportar: resuelve de una vez qué funciones existen, si el barrido de reutilización se crea, qué árbol se detecta y cómo se llaman tus atajos.
- [ ] En combate, `/trb check` no abre la ventana y lo dice en el chat.
- [ ] Opciones del juego → Atajos de teclado: aparece "TiboRoleBind" con "Abrir o cerrar TiboRoleBind"; al ponerle una tecla, abre y cierra la ventana.
- [ ] Con el juego en francés o alemán, la ventana sale en ese idioma y ningún texto se sale de su sitio.

Otros addons y API
- [ ] El menú de addons del minimapa tiene una entrada "TiboRoleBind" con el icono de la llave y abre la ventana.
- [ ] Opciones del juego → AddOns → "TiboRoleBind": sale la página y su botón abre la ventana.
- [ ] `/run print(#TiboRoleBind.API.v1.GetRoles("test"))` escribe 34 (36 en cazador y brujo). `/run local k=TiboRoleBind.API.v1.GetKeysForRole("test","builder") print(k[1].key, k[1].label)` escribe la tecla del generador.
- [ ] `/run TiboRoleBind.API.v1.SetHint("test", "<nombre de un hechizo con tecla>", 1, 0, 1)` rodea su tecla en morado; `/run TiboRoleBind.API.v1.ClearHint("test")` lo quita.
- [ ] Con Masque instalado: no sale ningún error "TiboRoleBind error Masque", el grupo "TiboRoleBind" aparece en Masque y cambia el aspecto de los iconos del visor sin descolocar los anillos. Con una barra broker: aparece el lanzador "TiboRoleBind".

Raciales nuevas
- [ ] No-muerto: Cannibalize aparece en Autocura si la clase no la llena (si la llena, pasa a Utilidad o a un hueco libre vacío, o se queda sin tecla) y la tecla la lanza junto a un cadáver.
- [ ] Skyborne: `/trb list` enseña Walk On Air o Skysight. Si salen `empty`, anótalo: el ID puede no ser el bueno.
