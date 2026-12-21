# TiboRoleBind: manual

Addon para WoW Forever (Interface 16001) que asigna teclas por **roles** (interrupt, stun_main, builder…) y las aplica a cualquier clase como *override bindings*, sin tocar los binds del jugador. Licencia: GPL-3.0-or-later.

Estado: 0.1.0, beta. Ratones: Logitech G502 X Plus y genérico de 5 botones. Teclados: Español ISO, inglés de EE. UU. (ANSI), inglés del Reino Unido (ISO), francés (AZERTY) y alemán (QWERTZ). Dentro del juego se ha probado en muy pocos personajes; lo pendiente está en la [checklist de pruebas](test-checklist.es.md).

Idiomas: inglés, español, francés y alemán, según el idioma del juego (los textos en francés y alemán son traducción automática sin revisar por un jugador nativo). En la pantalla de atajos del juego hay una entrada "Abrir o cerrar TiboRoleBind" para ponerle la tecla que quieras.

Otros addons: TiboRoleBind aparece en el menú de addons del minimapa y en las opciones del juego (una página con un botón que abre su ventana). Si tienes una barra de tipo "broker" (Titan Panel, textos de datos de ElvUI) sale en ella como lanzador, y si tienes Masque puedes cambiar el aspecto de los iconos del visor desde Masque (grupo "TiboRoleBind"). Para autores de addons hay una API pública en [docs/api.md](api.md); cómo se eligió está en [docs/research-phase8.md](research-phase8.md).

El criterio de la plantilla y de qué habilidad va en cada rol está contrastado con guías y fuentes en [docs/research-phase5.md](research-phase5.md). La investigación anterior está en [docs/research-phase1.md](research-phase1.md) (API, Pícaro, Paladín) y [docs/research-phase4.md](research-phase4.md) (resto de clases, reparto de roles propuesto, macros por actitud del guerrero y forma del druida, y límites conocidos como las habilidades de mascota).

## Instalación

1. Localiza la carpeta de AddOns de Forever. Según las fuentes es `_forever_/Interface/AddOns/` dentro de la instalación de World of Warcraft (sin confirmar; es la carpeta donde ya tengas otros addons de Forever):
   - Windows: `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`
   - macOS: `/Applications/World of Warcraft/_forever_/Interface/AddOns/`
2. Copia dentro la carpeta `TiboRoleBind` del repositorio, de modo que quede `…/AddOns/TiboRoleBind/TiboRoleBind.toc`.
3. Reinicia el juego (o `/reload` si ya estaba instalado) y activa TiboRoleBind en la lista de addons.

## Configuración del ratón (G HUB)

El juego ve por sí solo la rueda (arriba y abajo), el clic de rueda y los dos botones laterales del pulgar. Los otros seis botones del G502 X Plus necesitan que G HUB les asigne una tecla. Los nombres son los que enseña G HUB.

1. Si G HUB dice que el ratón está en modo de memoria integrada ("on-board memory mode"), actívale el control por software; en ese modo no deja asignar nada ni cambiar de perfil según el juego. G HUB tiene que quedar abierto mientras juegas.
2. Elige arriba el perfil de World of Warcraft (créalo si no existe), para que las teclas solo valgan dentro del juego.
3. Entra en el ratón, abre *Assignments* → *Keys* y arrastra cada tecla a su botón en el dibujo:

| Botón | Nombre en G HUB | Tecla |
|---|---|---|
| Inclinar rueda a la izquierda | G7 | F8 |
| Inclinar rueda a la derecha | G8 | F9 |
| Al fondo del pulgar, delante de los dos laterales | G5 | F10 |
| Junto al clic izquierdo, el cercano a la mano | G11 | F11 |
| Junto al clic izquierdo, el lejano | G10 | F12 |
| Detrás de la rueda (el de abajo; el de arriba cambia el modo de la rueda y no se puede asignar) | G9 (lo lleva impreso; así lo llama la guía de Logitech) | F7 |

`/trb setup` y la pestaña Ratón enseñan esta misma lista. Ojo: la plantilla usa la rueda para `interrupt` y `stun_main`, así que mientras TiboRoleBind esté activo la rueda sola deja de hacer zoom. El zoom son dos roles más, "Zoom +" y "Zoom -", que la plantilla pone en `Shift+rueda`: se ven en el visor al mantener Shift y se pueden mover a otra tecla como cualquier rol.

## Primer arranque

La primera vez que carga el addon en la cuenta aparece un panel de bienvenida: explica que TiboRoleBind gestiona unas teclas por rol sin modificar las tuyas, deja elegir teclado y ratón y, si la plantilla usa la rueda, ofrece "Dejar la rueda para el zoom" (quita de la plantilla de la cuenta las entradas de la rueda; se puede deshacer en la pestaña Compartir). También avisa de que hay un visor en pantalla y cómo moverlo, de la segunda capa de teclas, de que una tecla usada hace solo lo que el visor enseña (nada mientras su rol no tenga hechizo, nada con un modificador sin hechizo), de que tus atajos del juego en esas teclas dejan de funcionar y, si el ratón lo necesita, de que hay botones que asignar antes en su programa. Se vuelve a abrir con `/trb welcome`.

## Ventana (`/trb`)

Los textos salen en español si el cliente está en español (esES o esMX) y en inglés en el resto. En la cabecera están las cinco pestañas. La ventana se abre con `/trb` (o su forma larga, `/tiborolebind`, que admite los mismos comandos) o con el botón del minimapa. Se agranda a lo ancho y a lo alto arrastrando el agarre de su esquina inferior derecha (nunca queda más pequeña que su tamaño por defecto) y vuelve a abrirse con ese tamaño; doble clic en el agarre le devuelve el de por defecto. La bienvenida y la ventana de `/trb check` se cambian de tamaño igual.

**Teclado**. Cada tecla asignada enseña el icono del hechizo que le toca a tu personaje. El borde dice el estado: verde = asignada, rojo = rol sin hechizo en este personaje (con una marca `!`), gris = libre; las teclas que no se pueden usar salen más oscuras.

- **Asignar**: pulsa una tecla (queda con borde dorado) y después un rol de la paleta de abajo. También puedes arrastrar el rol encima de la tecla. Un segundo clic en la tecla la deselecciona.
- **Buscar un rol**: sin ninguna tecla seleccionada, pulsar un rol de la paleta selecciona la tecla o el botón donde está, cambiando de pestaña si hace falta.
- **Panel de la derecha**: enseña la tecla seleccionada, su rol, el hechizo, la descripción y, si no hay hechizo, el motivo. Desde ahí se cambia el **rango** (solo en hechizos con rangos: el más alto, o uno menor para gastar menos maná; la tecla y el visor lo marcan con `R` y el número), el **objetivo** (normal, tú, el foco o lo que esté bajo el cursor; con este último, si no hay nadie bajo el cursor la tecla no hace nada) y se **quita** la asignación. El clic derecho sobre la tecla también la quita.
- **Capa**: Ninguna / Shift / Ctrl / Alt eligen qué capa se ve y se edita.
- **Paleta**: los roles van en tres grupos (rotación, reacción, defensa y utilidad). El rol de la tecla seleccionada sale resaltado.
- **Teclado: …**: cambia de distribución (Español ISO, inglés de EE. UU. ANSI, inglés del Reino Unido ISO, francés AZERTY, alemán QWERTZ). La primera vez se elige según el idioma del juego: Español ISO con el cliente en español, AZERTY en francés, QWERTZ en alemán, EE. UU. en el resto. Vale para toda la cuenta. Solo cambia el dibujo y las etiquetas; las letras y los números funcionan igual en todas. Se da por hecho que el juego nombra cada tecla por la letra que escribe (no se encontró ninguna fuente que lo diga), así que en AZERTY y QWERTZ las letras se dibujan donde están en ese teclado. La plantilla por defecto sigue al teclado: en AZERTY usa `A` y `W` donde QWERTY tiene `Q` y `Z`, para no caer sobre las teclas de movimiento (ZQSD), y en QWERTZ usa `Y` en lugar de `Z`. Al cambiar de teclado, una plantilla que siga siendo la de por defecto se cambia sola a la del teclado nuevo; si ya la has tocado, se queda como está. En AZERTY la fila de números no tiene nombre hasta que la calibras, porque no se sabe cómo la llama el juego: los roles de `1` a `5` necesitan que les des tecla.
- **Cambios para: Todos los personajes / Este personaje**: debajo del dibujo (también en la pestaña Ratón). En "todos los personajes" los cambios van a la plantilla de la cuenta, como siempre. En "este personaje" asignar, quitar o cambiar el objetivo de una tecla se guarda como una diferencia solo para ese personaje; el resto de la plantilla sigue viniendo de la cuenta. Las teclas con diferencia llevan una barra azul en el borde izquierdo, y el panel de la derecha dice qué tiene la cuenta en esa tecla y ofrece "Usar la tecla de la cuenta". "Descartar diferencias (n)" las quita todas (pide un segundo clic). Si editas la cuenta en una tecla donde este personaje tiene diferencia, el cambio vale para los demás y la ventana lo avisa.
- **Poner un hechizo u objeto concreto en una tecla**: arrastra el hechizo desde el libro, o el objeto desde la bolsa o desde tu equipo (un abalorio), y suéltalo sobre la tecla del dibujo o sobre el panel de la derecha. Si la tecla ya tiene rol, ese rol pasa a lanzar eso en este personaje (y lo hará en todas sus teclas). Si no tiene rol, toma un hueco libre que no lance nada en este personaje, como tecla propia del personaje, sin tocar la plantilla de la cuenta. La línea de ayuda dice qué rol ha quedado. "Elegir qué lanza..." lleva a la pestaña Roles con ese rol abierto, para escogerlo de la lista o volver al valor de la clase.
- **En el juego: …**: el panel de la derecha enseña qué hace esa tecla en tus atajos propios (por ejemplo el zoom en la rueda), que es lo que TiboRoleBind tapa mientras esté asignada.
- **Calibración**: se empieza desde la pestaña General ("Calibración de teclas") y se hace aquí. Sirve para las teclas cuyo nombre en el juego TiboRoleBind no conoce (los signos de puntuación; en el español, `º ' ¡ ` + ñ ´ ç < , . -`; en AZERTY también la fila de números): salen oscuras y no se les puede dar rol hasta enseñárselas. Mientras calibras, pulsa en el dibujo una tecla oscura y después esa misma tecla en tu teclado; repite con las que quieras y pulsa "Terminar calibración". Esc cancela la tecla en curso. Se guarda aparte para cada distribución y vale para toda la cuenta.

**Ratón**. Silueta de un ratón vista desde arriba, con un marcador por botón y una línea hasta su etiqueta; funciona igual que el teclado. La silueta es genérica y las posiciones aproximadas (están tomadas del dibujo de G HUB). Arriba a la derecha, una lista elige el perfil de ratón; bajo la paleta aparece lo que hay que asignar en G HUB.

**Roles**. Lista de los 34 roles (36 en cazador y brujo, que añaden "Mascota ataca" y "Mascota vuelve": mandan a la mascota contra tu objetivo o la llaman, no tienen tecla por defecto y se asignan como cualquier otro rol desde la fila "Mascota" de las pestañas Teclado y Ratón) con lo que lanza cada uno en este personaje y, a la derecha de cada fila, la tecla o el botón donde está (`M5`, `Up` y `Dn` para la rueda, `S-` delante para Shift). Al pulsar un rol se ve su descripción, la lista de hechizos por defecto de la clase (en gris los que no conoces) y tres formas de cambiarlo:

- pulsar uno de los iconos de "Usar otro hechizo" (son los hechizos de la tabla de la clase que el personaje conoce);
- arrastrar un hechizo del libro o un objeto de las bolsas a la caja (así se eligen la poción y la montura);
- "Volver al valor de la clase".

Debajo de la lista está el botón "Árbol de talentos". En automático TiboRoleBind usa el árbol que le dice Hekili Forever, si lo tienes instalado y encendido en General; si no (o si Hekili no lo dice), el árbol en el que tienes más puntos, leído del juego. Sin puntos gastados, o con los mismos puntos en dos árboles, el botón dice "sin detectar" y hay que elegirlo a mano; pulsándolo se fuerza Arcano, Fuego o Escarcha (Sagrado, Protección o Reprensión). Sirve para los casos en que el hechizo correcto no depende de un talento: el mago de Fuego usa Fireball como generador y el paladín de Protección mantiene Seal of Fury. Si la detección no funciona en Forever el botón dice "sin detectar" y la tabla se comporta como antes, así que entonces hay que elegirlo a mano. Las demás clases tienen el mismo botón con sus tres árboles. En sacerdote, chamán, brujo y druida también cambia alguna tecla libre: el árbol recibe el hechizo que piden sus prioridades de Hekili Forever en el sitio de otro que ese árbol no usa (por ejemplo, el druida de Equilibrio tiene Moonkin Form donde los demás tienen la forma de oso). En el mago pasa lo mismo con Arcane Missiles y Cone of Cold. En guerrero, pícaro y cazador no cambia ninguna tecla: el botón solo sirve para pasarle el árbol a Hekili Forever (ver General). En el druida, "Feral" le pasa a Hekili su árbol de gato; el de oso (`guardian`) se elige con `/hekili spec guardian`.

Debajo de la lista, el pícaro tiene un botón "Daga en la mano principal" y el guerrero "Escudo equipado". En automático TiboRoleBind mira lo que llevas puesto y se actualiza al cambiar de arma (fuera de combate); pulsando el botón se fuerza a sí o a no. Los hechizos que exigen esa arma (Ambush; Shield Bash, Shield Block, Shield Wall, Shield Slam) solo se usan si la tienes. Si cambias de arma en combate, los binds no cambian hasta que el combate termina.

**Macro de cada rol**. Debajo, una caja enseña la macro que TiboRoleBind usa para ese rol (por ejemplo `/targetenemy`, `/startattack` y `/cast Sinister Strike` en el builder del pícaro). Puedes editarla y pulsar "Guardar macro": desde ese momento la tecla usa tu texto tal cual, en ese personaje. Ejemplo para que el builder lance Riposte cuando esté disponible:

```
/targetenemy [noharm][dead]
/startattack [nostealth]
/cast Riposte
/cast Sinister Strike
```

- Tu macro sustituye todo lo que TiboRoleBind genera para ese rol: objetivo automático, autoataque, cambios por actitud, forma o sigilo y el objetivo "foco" de la tecla. Lo que quieras conservar, déjalo escrito.
- Máximo 255 caracteres, el límite del juego. No gasta huecos de macro.
- El visor enseña el icono del primer hechizo de la macro que se pueda lanzar en ese momento (Riposte cuando se activa, Sinister Strike el resto del tiempo).
- Elegir un hechizo u objeto para el rol, o "Volver al valor de la clase", quita tu macro.

La elección es por personaje y se marca con `*`. Con doble especialización (nivel 40), el árbol elegido a mano y lo que eliges para cada rol se guardan aparte en cada una: al cambiar de especialización vuelven los de esa. La primera vez que usas la segunda empieza sin elecciones (árbol automático). Las teclas, los huecos libres y el visor son los mismos en las dos. Si eliges un hechizo a mano en un rol del guerrero o del druida, deja de cambiar por actitud, forma o sigilo.

**Compartir**. *Exportar* escribe la plantilla en la caja de texto como una sola línea y la deja seleccionada (Ctrl+C para copiar, Cmd+C en macOS). Para importar, pega una línea en la caja y pulsa *Importar*: sustituye la plantilla entera. Si alguna entrada no se entiende o dos usan la misma tecla, no se cambia nada y el chat dice por qué. Solo viaja la plantilla; la calibración y las elecciones de hechizo de personaje no. Exportar incluye las diferencias de teclas de este personaje; importar sustituye solo la plantilla de la cuenta y, con "Mensajes en el chat" visible, avisa si el personaje conserva diferencias encima. Caben 36; si hay más, dice cuántos faltan.

*Deshacer último cambio de teclas* deshace el último cambio de teclas: una tecla asignada o quitada, una importación, el restablecimiento de la plantilla, "Dejar la rueda para el zoom", el cambio de "Segunda capa" o "Descartar diferencias". Es lo mismo que el botón "Deshacer" de las pestañas Teclado y Ratón. Guarda un solo nivel: pulsarlo otra vez vuelve a donde estabas.

**Aspecto**. Cómo se ve el visor en pantalla. Las dos primeras filas son de este personaje; el resto vale para toda la cuenta, salvo que el personaje tenga encendido "Visor" en "Ajustes propios" (pestaña General): entonces es su propia copia. Los cambios se ven al momento en el visor.

- *Visor*: mostrarlo u ocultarlo; recolocarlo bajo el centro de la pantalla; su tamaño (del 60 al 160 %) y su opacidad (del 20 al 100 %), con deslizadores; la separación entre iconos (de 0 a 12 píxeles); "Solo en combate" (se oculta fuera de combate); el orden de los grupos (teclado y ratón, o al revés para zurdos); mostrar u ocultar las teclas de movimiento y las teclas cuyo rol no tiene hechizo; y mostrar u ocultar la etiqueta "TiboRoleBind" de encima (oculta, el visor se sigue arrastrando desde ese sitio).
- *Iconos*: "Aviso de tecla" (cómo se marca la tecla recomendada: trazos en movimiento alrededor del icono, el brillo que usa el juego, un destello, o un anillo simple; los tres primeros los dibuja la librería LibCustomGlow, que viene con Hekili Forever, y sin ella solo hay anillo; los tres cuadros de color de al lado cambian el color de la rotación, la defensiva y el corte, que por defecto son azul, verde y rojo: clic abre el selector de color del juego y clic derecho devuelve el color por defecto); "Separación del aviso" (a cuántos píxeles por fuera del icono va la marca, de 0 a 8; si el brillo queda encima del icono, súbelo); mostrar u ocultar los nombres de tecla y su tamaño; el destello al pulsar, con su cuadro de color; los números que el juego escribe sobre el barrido de reutilización; y el tinte rojo de fuera de alcance.

**General**. Los ajustes que no son de una tecla concreta, en cuatro bloques, y debajo "Atajos del juego tapados por TiboRoleBind": tus propios atajos del juego que están en una tecla que TiboRoleBind usa (por ejemplo `1  Botón de acción 1` o `Up  Acercar cámara`), que no hacen nada en esa tecla mientras TiboRoleBind está encendido y vuelven al apagarlo (en el pícaro, que tiene una fila más en Teclas, se ven cinco y el resto se cuenta). Los cuatro bloques:

- *Este personaje*: encender o apagar las teclas de TiboRoleBind, y "Ajustes propios", con un botón por grupo de ajustes: "Teclas" (las filas del bloque Teclas que van sobre "Segunda capa"), "Visor" (el aspecto del visor, pestaña Aspecto) y "Addon" (las cuatro primeras filas del bloque Addon, incluido dónde está el botón del minimapa). Apagado, el personaje usa los ajustes de la cuenta, como todos. Encendido, guarda su propia copia de ese grupo: la primera vez empieza con los valores de la cuenta, así que en ese momento no cambia nada, y desde entonces lo que cambies en ese grupo vale solo para él. Al volver a apagarlo usa otra vez los de la cuenta y su copia se guarda para la próxima vez que lo enciendas.
- *Teclas*: "Cursor primero" (los cortes, el control largo y los hechizos amistosos van a la unidad bajo el cursor), "Hechizos encadenados" (encendido, una tecla lanza antes del suyo un hechizo que va fuera del cooldown global, como Judgement antes de Holy Strike; apagado, ninguna tecla lanza dos y los que iban encadenados pasan a tecla propia: en el paladín Judgement al remate, Hammer of Wrath a `Shift+T` y Swift Judgement a la `1`; en el pícaro Riposte a `Shift+T`; en el druida oso Feral Charge a la tecla de movilidad), "Teclas vacías", "Teclas con el visor" (ver [Visor en pantalla](#visor-en-pantalla)) y, solo en el pícaro, "Pick Pocket primero" (apagado por defecto; encendido, sus teclas de apertura en sigilo, la de apertura, la de aturdir y la de Garrote, y, pulsadas en sigilo, las de golpe directo, la del generador, la de Shank y la de Death Mark, lanzan Pick Pocket y después su golpe en la misma pulsación, pero solo si tu objetivo es un enemigo vivo que no es un jugador ni lo controla uno, como su mascota; sin objetivo no lo lanzan. Fuera de sigilo las de golpe lanzan solo el golpe, y los remates, el control (Gouge, Blind, Sap, Kidney Shot) y Ghostly Strike fuera de sigilo nunca lanzan Pick Pocket. Va aparte de "Hechizos encadenados": funciona con ellos encendidos o apagados. Las teclas cambian con el objetivo solo fuera de combate: si te vas de combate con Vanish, la tecla queda como la dejó el último objetivo que tuviste fuera de combate. El nombre de la fila es el del hechizo en tu idioma); estas filas son de la cuenta o de este personaje según "Ajustes propios". Después, siempre para toda la cuenta: "Segunda capa" y la rueda del ratón normal o invertida (para sistemas que la informan al revés, como macOS con desplazamiento natural).
- *Addon*: "Hekili Forever" (si tienes ese addon, el visor marca la tecla del hechizo que recomienda; sin él, el botón dice "No instalado"; además, al elegir a mano un árbol de talentos en la pestaña Roles, TiboRoleBind se lo pasa a Hekili, y volver a "automático" no lo deshace: para eso está `/hekili spec`), "Próximos hechizos" (la pestaña Roles dice, bajo lo que lanza un rol, qué hechizo de la clase lo ocupará después y a qué nivel, por ejemplo "Nivel 44: Hammer of Wrath"), "Mensajes en el chat" (oculto por defecto: TiboRoleBind no escribe en el chat sus avisos ni las confirmaciones de los botones; visible, sí. Los errores, las respuestas a los comandos `/trb` y los rechazos, como una importación fallida, salen siempre) y mostrar u ocultar el botón del minimapa; estas cuatro son de la cuenta o de este personaje según "Ajustes propios". Después, siempre para toda la cuenta: "Calibración de teclas" (ver la pestaña Teclado) y restablecer la plantilla de teclas por defecto (pide un segundo clic para confirmar).
- *Aspecto*: el tamaño de todas las ventanas Tibo y su tema, en todos tus personajes.

**Botón del minimapa**. Un botón redondo con el icono de una llave en el borde del minimapa, como los de otros addons: clic izquierdo abre la ventana, clic derecho muestra u oculta el visor y arrastrándolo se mueve alrededor del minimapa. Se oculta desde la pestaña General o con `/trb minimap`.

Los cambios de la plantilla valen para todos los personajes de la cuenta, salvo los hechos en "Cambios para: Este personaje". El botón "Deshacer", bajo el dibujo, deshace el último cambio (un solo nivel; pulsarlo otra vez lo rehace). En esas dos pestañas, una esquina dorada marca las teclas que tienen además un rol en otra capa, cada botón de capa dice cuántos roles tiene, y los huecos libres de la paleta llevan el icono de lo que lanzan en este personaje.

La ventana se dibuja solo con texturas de color (planas, con capas translúcidas para el relieve y la sombra), sin ficheros de imagen. Cada grupo de roles tiene un color (Rotación naranja, Reacción violeta, Defensa y utilidad verde, Huecos libres azul claro, Mascota tostado) que llevan sus fichas de la paleta, el borde y el frente de las teclas y la lista de Roles; rojo es un rol sin hechizo, azul una tecla cambiada en este personaje y la esquina dorada un rol en otra capa. Las fichas en gris son roles sin tecla en la capa que se está editando. Los ajustes de sí/no son interruptores, y teclado, ratón, objetivo, rango, árbol de talentos, equipo y aviso de tecla se eligen en listas desplegables. La ayuda de cada ajuste sale al pasar el ratón, en un tooltip y en el panel de ayuda del pie de General y Aspecto; la barra de estado de la ventana dice en Teclado y Ratón qué hacer a continuación. Aspecto tiene además una muestra del visor con seis teclas del personaje, que cambia con la separación, la opacidad, los nombres de tecla, los colores del aviso y el destello; Compartir lista debajo cada rol con sus teclas. La pestaña Roles agrupa los roles: un clic en la cabecera de un grupo lo abre. En [docs/preview](preview) hay una previsualización de las pestañas Teclado, Ratón, Roles y General generada fuera del juego con [tools/preview.lua](../tools/preview.lua): carga el addon contra una imitación de la API de WoW y dibuja las posiciones que calcula. Sirve para ver solapes y alineación, no el aspecto real: los cuadrados de color hacen de iconos y las fuentes no son las del juego.

## Huecos libres

Además de los 19 roles con función y los dos de zoom hay quince huecos libres ("Libre 1" a "Libre 15"). No significan nada por sí mismos: sirven para dar tecla a las habilidades de cada clase que no encajan en ningún rol, de la más pulsada a la menos. El número sigue la calidad de la tecla que les da la plantilla por defecto: Libre 1 en la `F`, Libre 2 en el botón G10 del ratón (el lejano junto al clic izquierdo), Libre 3 a 8 en `T`, `G`, `5`, `V`, `X` y `Z`, y Libre 9 a 15 en la capa Shift (`Shift+T`, `R`, `F`, `2`, `C`, `V`, `X`), que lleva "la otra versión" de la tecla de debajo, los cooldowns largos y la preparación (actitudes, auras). Cuando un hueco lista varias habilidades, lanza la primera que el personaje conozca y que valga para su forma o su árbol. En un ratón sin el botón G10, Libre 2 se queda en la `5` y Libre 5 y 6 pasan a `Shift+1` y `Shift+4`.

Teclas sin modificador y el botón G10 (Libre 1 a 8):

| Tecla | Guerrero | Paladín | Pícaro | Cazador | Mago |
|---|---|---|---|---|---|
| `F` | Sunder Armor | Holy Shock | Shank | Sniper Shot / Mongoose Bite | Scorch |
| G10 (ratón) | Overpower / Revenge | Holy Shield / Holy Wrath | Garrote (sigilo) / Ghostly Strike y después Garrote / Riposte | Strider Kick / Raptor Strike | Arcane Missiles / Ice Lance |
| `T` | Heroic Strike | Blessing of Protection | Death Mark | Summon Hawk | Cone of Cold / Arcane Wrath |
| `G` | Spearing Strike | Blessing of Kings / Blessing of Might | Premeditation | Immolation Trap | Blizzard / Flamestrike |
| `5` | Slam | Templar's Bulwark | Cold Blood | Rapid Fire | Presence of Mind |
| `V` | Bloodrage | Divine Favor / Seal of Wisdom | Pick Pocket (sigilo) / Preparation (combate) |  | Frostbolt / Arcane Blast |
| `X` | Thunder Clap | Righteous Fury | Distract | Tranquilizing Shot / Viper Sting | Cold Snap / Frost Ward |
| `Z` | Demoralizing Shout |  |  | Flare / Scare Beast | Shoot / Arcane Intellect |

| Tecla | Sacerdote | Chamán | Brujo | Druida |
|---|---|---|---|---|
| `F` | Devouring Plague | Lightning Bolt / Cure Poison / Cure Disease | Bane of Agony | Shred / Demoralizing Roar / Faerie Fire |
| G10 (ratón) | Shadow Word Death | Fire Nova | Siphon Life / Conflagrate / Searing Pain | Shifting Power / Growl / Thorns |
| `T` | Vampiric Embrace | Windfury Totem / Strength of Earth Totem | Curse of the Elements / Curse of Weakness | Rip / Enrage / Insect Swarm |
| `G` | Penance | Water Shield | Wrack / Siphon Life / Drain Soul | Cower / Challenging Roar / Innervate |
| `5` | Starshards / Shadowguard / Dark Sacrifice | Mana Spring Totem / Healing Stream Totem | Shadow Bolt |  |
| `V` |  | Tremor Totem | Searing Pain |  |
| `X` | Renew | Rockbiter Weapon / Windfury Weapon | Bane of Havoc / Curse of Exhaustion / Curse of Tongues | Remove Curse / Abolish Poison |
| `Z` | Shoot / Power Word Fortitude | Flametongue Weapon / Frostbrand Weapon | Shoot / Create Healthstone | Hibernate / Soothe Animal |

Capa Shift (Libre 9 a 15):

| Tecla | Guerrero | Paladín | Pícaro | Cazador |
|---|---|---|---|---|
| `Shift+T` | Cleave | Hammer of Wrath | Riposte | Raptor Strike |
| `Shift+R` | Sweeping Strikes |  |  |  |
| `Shift+F` | Recklessness / Retaliation |  |  | Mongoose Bite |
| `Shift+2` | Challenging Shout | Seal of Righteousness |  |  |
| `Shift+C` | Battle Stance | Retribution Aura |  | Call Pet |
| `Shift+V` | Defensive Stance |  |  | Revive Pet |
| `Shift+X` | Berserker Stance |  |  | Aspect of the Beast |

| Tecla | Mago | Sacerdote | Chamán | Brujo |
|---|---|---|---|---|
| `Shift+T` |  | Elune's Grace / Hex of Weakness / Touch of Weakness / Feedback | Strength of Earth Totem | Curse of Recklessness |
| `Shift+R` |  |  |  | Hellfire |
| `Shift+F` | Frostfire Bolt |  |  | Bane of Doom |
| `Shift+2` |  |  | Mana Tide Totem | Soul Fire |
| `Shift+C` |  |  |  | Amplify Curse |
| `Shift+V` |  |  |  |  |
| `Shift+X` |  | Shadowform | Totemic Call / Totemic Recall | Curse of Weakness |

El druida no usa la capa Shift: sus formas ya reparten las teclas.

- Cada clase los trae rellenos con las habilidades sin rol más usadas según las guías de Forever. En el pícaro, por ejemplo: Shank, Ghostly Strike, Death Mark, Premeditation y Distract. La tabla completa y las fuentes están en [docs/research-phase5.md](research-phase5.md).
- Cada personaje puede poner otra cosa: en la pestaña Roles, selecciona el hueco y elige un hechizo, arrastra uno del libro o un objeto, o escribe una macro.
- En la plantilla por defecto, Libre 1 está en `F` y el resto en `5`, `T`, `G`, `X` y `Z`, que son las mejores teclas que quedaban libres según las guías de atajos. Si ya tenías una plantilla guardada, se añaden solos en esas teclas siempre que no las tuvieras ocupadas.
- Un hueco cuya habilidad no tengas aprendida no ocupa la tecla: sigue haciendo lo que haga en el juego.

## Raciales

No hay un rol "racial": cada habilidad racial va en el rol de su función, pero solo si tu clase no tiene ningún hechizo para ese rol, ni aprendido ni por aprender. Así, aprender un hechizo nunca la cambia de tecla.

| Racial | Rol |
|---|---|
| Blood Fury, Berserking | cd_offensive |
| War Stomp | stun_main |
| Will of the Forsaken | panic |
| Stoneform | defensive_minor |
| Escape Artist | mobility |
| Shadowmeld, Perception | utility |
| Cannibalize | self_heal_ooc |
| Walk On Air (Skyborne) | utility |
| Skysight (Skyborne) | mobility |

Los identificadores de las raciales Skyborne vienen de una sola fuente; si alguno no fuera correcto, esa racial simplemente no aparece.

Si la clase tiene hechizos para ese rol (aunque aún no los hayas aprendido), la racial va a otro rol con tecla que tu clase no llene nunca. El criterio:

1. Primero busca entre los roles de su mismo tipo, empezando por la tecla más accesible. Las raciales de reacción (Will of the Forsaken, Stoneform, Escape Artist, War Stomp, Skysight) prueban corte, aturdir, control rápido, defensa menor, pánico, defensa mayor, movilidad y control largo. Las ofensivas (Blood Fury, Berserking) prueban CD ofensivo, área, DoT, beneficio, apertura, remate y generador. Las de utilidad (Shadowmeld, Perception, Cannibalize, Walk On Air) prueban utilidad y autocura.
2. Si no hay ninguno, prueba los huecos libres, del 1 al 8.
3. Si tampoco, prueba los roles de los otros tipos, también las de utilidad: mejor una tecla de combate que una que cambie después.
4. Solo si ningún rol con tecla queda libre para siempre (el guerrero los llena todos) se conforma con uno que hoy esté vacío. Ahí sí puede moverse cuando aprendas el hechizo de ese rol.
4. Nunca ocupa poción ni montura. Si no queda ningún rol vacío con tecla, la racial se queda sin tecla.

La tecla de una racial recolocada puede cambiar al subir de nivel: cuando aprendes el hechizo del rol que ocupaba, la racial salta al siguiente rol vacío. Si la has puesto tú a mano en algún rol, no se mueve ni se duplica. Para elegir tú el sitio, en la pestaña Roles puedes ponerla en cualquier rol (aparece entre los iconos de "Usar otro hechizo") o juntarla con otro hechizo en la macro del rol. El orden es una elección de diseño. El botón G10 (junto al clic izquierdo, el lejano), que antes tenía la racial, queda libre en la plantilla por defecto. El reparto es una elección de diseño.

**Varita.** Sacerdote, mago y brujo la tienen en "Libre 6" (tecla `Z`): con un enemigo vivo seleccionado dispara la varita (`/cast !Shoot`, que no la corta al repetir la tecla) y sin él lanza el hechizo que ya tenía ese hueco. Los disparos de arco, arma de fuego o arrojadiza de guerrero y pícaro no están incluidos.

## Visor en pantalla

Mientras juegas, un panel pequeño enseña un icono por cada tecla asignada, en dos grupos: a la izquierda las teclas colocadas como en el teclado, a la derecha los botones del ratón colocados como en el ratón. Para zurdos, "Orden del visor" en la pestaña General (o `/trb hud swap`) intercambia los dos grupos; vale para toda la cuenta, o para este personaje si tiene encendido "Visor" en "Ajustes propios". Los modificadores (Shift, Ctrl, Alt y, en Mac, Cmd) tienen su propia casilla en el visor: pequeñas, la mitad de alto que una tecla, apiladas en una columna a la izquierda de las letras. Al mantener uno, su casilla se enciende en dorado y el visor pasa a enseñar las teclas de esa capa; las teclas que no tienen nada en esa capa salen vacías, y de verdad no hacen nada. La regla es que una tecla que TiboRoleBind usa hace solo lo que el visor enseña, con cualquier combinación de modificadores: su hechizo donde lo tiene y nada en el resto, incluidas las teclas cuyo rol no tiene hechizo en este personaje. Por sí solo el juego lanzaría el hechizo de la tecla sin modificador, o tu atajo propio si lo tenías; mientras TiboRoleBind está encendido ninguno de los dos funciona en esas teclas (los atajos tuyos salen en la lista de General). Con dos modificadores a la vez todas salen vacías. Los botones del ratón que solo envían una tecla porque se lo asignaste en su programa (los G del G502) cuentan como usados aunque no tengan rol: sin rol no hacen nada, en vez de lo que el juego tenga en esa tecla, y salen en el visor como casillas vacías. "Teclas vacías: Dejadas al juego", en General, quita esta regla: esas combinaciones vuelven a hacer lo que haría el juego y el visor enseña entonces el hechizo de la tecla sola. "Teclas con el visor", también en General, hace que ocultar el visor apague las teclas de TiboRoleBind en ese personaje y enseñarlo las encienda; el ocultado automático de "Solo en combate" no cuenta. Si Hekili pide un hechizo que solo tiene tecla con un modificador, el aviso rodea solo la casilla de ese modificador: la tecla no cambia ni se marca, porque sin el modificador no lo lanza. Al mantenerlo, la tecla enseña el hechizo y recibe el aviso. La capa Shift puede ir en otro modificador: "Segunda capa" en la pestaña General tiene un botón por modificador (Shift, Ctrl, Alt y Cmd, la tecla Comando de Mac); al elegir otro pasa las teclas del modificador anterior al nuevo, salvo las que ya estén ocupadas; los botones del ratón no se mueven y los demás personajes conservan sus teclas propias. Deshacer devuelve teclas y ajuste a la vez; una distribución importada llega con los modificadores con que se exportó. La ventana tiene también una capa `Cmd` para asignar teclas a mano. En la pestaña Aspecto, la fila "Teclas modificadoras" tiene un botón por modificador para enseñar u ocultar su casilla; Cmd empieza oculta fuera de Mac. Las teclas con las que te mueves (las que tengas asignadas en el juego a avanzar, retroceder, girar y desplazarte de lado) aparecen como casillas tenues con una flecha gris en el sentido del movimiento, solo para ver dónde descansa la mano; si TiboRoleBind usa una de ellas, se ve su icono. Se quitan con "Teclas de movimiento" en la pestaña General. Cada icono lleva la etiqueta de su tecla (en el G502 X, los nombres de G HUB: `M4` y `M5` para los laterales del pulgar, `Up`/`Dn` para la rueda, `Mid` para el clic de rueda, `G7`/`G8` para la inclinación, `G5`, `G10`, `G11` y `Rear` para el de detrás de la rueda).

- El icono es el del hechizo que saldría **ahora**: cambia al entrar en sigilo o al cambiar de actitud o forma.
- Al pulsar una tecla de TiboRoleBind, el borde de su icono destella en dorado durante 0,3 segundos. Marca la pulsación, no que el hechizo haya salido.
- Sale en gris y más oscuro si no puedes lanzarlo (fuera de sigilo, en otra actitud…) y con el barrido de reutilización encima.
- Una tecla cuyo rol no tiene hechizo en este personaje sale como casilla vacía y tenue, igual que las de movimiento.
- El nombre de la tecla lleva contorno, como los atajos de las barras del juego, para leerse sobre cualquier icono.
- Se tiñe de azul si solo te falta maná, ira o energía, como en las barras del juego.
- Se tiñe de rojo si el hechizo no alcanza a tu objetivo. Sin objetivo, o con hechizos sin alcance, se ve normal. El gris y el azul tienen preferencia sobre el rojo.
- Tamaño, opacidad, separación y "Solo en combate" se ajustan en la pestaña Aspecto. Con "Solo en combate" el visor puede figurar como visible y no verse hasta que empiece una pelea.
- Al mantener Shift, Ctrl o Alt enseña esa capa: las teclas que tienen algo en esa capa cambian de icono, las que no lo tienen siguen enseñando el suyo, y aparecen las que solo existen en esa capa (por ejemplo la montura en Shift+Z).
- Se mueve arrastrando el texto "TiboRoleBind" de su esquina; la posición se guarda por personaje y no puede quedar fuera de la pantalla. Los iconos no capturan el ratón.
- Se oculta y se muestra con `/trb hud`, desde la pestaña Aspecto o con el clic derecho en el botón del minimapa.

En combate el juego puede proteger los datos de reutilización. Si rechaza pintarlos, el visor sigue enseñando los iconos sin el barrido y lo avisa una vez en el chat.

## Plantilla por defecto

Pensada para moverse con WASD y ratón de diestro (es una elección de diseño, no una medición):

| Dónde | Roles | Por qué |
|---|---|---|
| Pulgar detrás / delante | builder / finisher | Lo que más se pulsa, sin soltar ningún dedo de movimiento. Cuál de los dos es más cómodo depende del agarre |
| Rueda arriba / abajo | interrupt / stun_main | Reacciones rápidas; `Ctrl+rueda arriba` corta al foco; `Shift+rueda` hace zoom |
| Clic de rueda, G5 (fondo del pulgar) | defensive_minor, panic | Reacciones menos frecuentes |
| G11 y G10 (junto al clic izquierdo) | defensive_major, Libre 2 | Dos de los mejores botones del ratón: la defensa de emergencia sin soltar WASD y la segunda habilidad sin rol más pulsada |
| Q, E, R, F | opener, cc_quick, aoe, Libre 1 | Junto a WASD. Libre 1 lleva la habilidad sin rol más usada de cada clase (Shank en el pícaro) |
| 1, 2, 3 | cd_offensive, dot, maintain_buff | Pulsaciones planificadas |
| C, Shift+Z | self_heal_ooc, mount | Poco frecuentes |
| 4 | utility | Rol situacional |
| T, G, 5, V, X, Z | Libre 3 a Libre 8 | Las mejores teclas que quedaban, de más a menos cómoda |
| Inclinar rueda (G7, G8), G9 (detrás de la rueda) | mobility, cc_long, potion | Botones incómodos para lo que se pulsa poco |

La plantilla guardada no cambia sola al actualizar el addon. Para cargar la nueva, usa "Plantilla de teclas" en la pestaña General (pierdes los cambios que hubieras hecho en la tuya).

## Macros que genera

Todas las teclas de TiboRoleBind pulsan un botón invisible propio que ejecuta una macro escrita por el addon. Siguen lo que recomiendan las guías de macros de Forever; las fuentes y lo que se ha dejado fuera están en [docs/research-phase6.md](research-phase6.md). Lo que puede llevar cada una:

- **Objetivo y autoataque** en los golpes: `/targetenemy [noharm][dead]` coge el enemigo más cercano si no tienes objetivo, es amistoso o está muerto (ojo: tras matar a uno ataca al siguiente), y `/startattack [nostealth]` empieza a pegar aunque te falten recursos. En el cazador y el brujo, también `/petattack`.
- **Varios hechizos en una tecla**: el juego lanza el primero que se pueda. Riposte antes de Sinister Strike, Judgement junto a los golpes del paladín, Maul con los del oso.
- **Cortar tu propio lanzamiento** (`/stopcasting`) antes de un corte o un botón de emergencia.
- **Dejar de atacar** (`/stopattack`) en los controles que se rompen con daño.
- **Baile de actitudes** del guerrero: en la actitud equivocada, la primera pulsación cambia y la segunda lanza.
- **Salir de la forma** (`/cancelform`) antes de una cura o un hechizo de lanzador del druida o del chamán.
- **Reutilizaciones largas protegidas**: las defensivas y de pánico solo salen en combate, y las ofensivas solo con un enemigo vivo seleccionado, para que una pulsación suelta no las gaste. El pánico del pícaro lanza Vanish en combate y entra en Stealth fuera.
- **Cursor primero**: los cortes y el control largo van al enemigo bajo el cursor si lo hay; las disipaciones y bendiciones, al aliado bajo el cursor, luego a tu objetivo y luego a ti. Se apaga en la pestaña General.

Ejemplos:

```
/targetenemy [noharm][dead]
/startattack [nostealth]
/cast Riposte
/cast Sinister Strike
```

```
/stopcasting
/cast [@mouseover,harm,nodead,stance:3][stance:3] Pummel; Berserker Stance
```

La macro exacta de cada rol se ve, y se puede cambiar, en la pestaña Roles. Si una macro pasara de 255 caracteres, TiboRoleBind se queda solo con la línea del hechizo.

## Avisos al aprender hechizos

Con "Mensajes en el chat" visible (pestaña General; viene oculto), cuando aprendes un hechizo o gastas un punto de talento y eso cambia lo que lanza una tecla, TiboRoleBind lo dice en el chat, una línea por tecla: `V (Defensa mayor) ahora lanza Divine Shield.` No avisa al entrar al juego, ni por los cambios que haces tú en la ventana, ni al cambiar de arma.

## En combate

El juego no deja cambiar teclas en combate, así que TiboRoleBind espera a que termine. Mientras espera:

- con "Mensajes en el chat" visible, lo dice una vez en el chat ("in combat: binds will be applied when combat ends");
- la ventana lo avisa en rojo en la cabecera;
- si todavía no se ha aplicado nada en la sesión (por ejemplo tras un `/reload` en mitad de una pelea, o si el personaje se queda atascado en combate), el visor aparece igualmente con los iconos en gris y el título "TiboRoleBind: esperando a salir de combate".

Al entrar al juego las teclas se aplican en el primer instante, sin esperar, por si el juego todavía lo permite en ese momento aunque estés en combate.

## Si algo no funciona

TiboRoleBind escribe en el chat, en rojo y una sola vez, cualquier error interno ("TiboRoleBind error ..."), tengas o no activados los errores de Lua. `/trb debug` resume el estado: si las teclas están activadas, cuántas se han aplicado, si el juego te considera en combate (en combate no se puede aplicar nada: se aplica al salir), dónde está el visor y la lista de errores de la sesión. Con ese texto se puede saber qué falla.

## Comandos

| Comando | Qué hace |
|---|---|
| `/trb` | Abre o cierra la ventana |
| `/trb list` | Lista en el chat cada tecla con su rol y el hechizo resuelto |
| `/trb apply` | Vuelve a aplicar los binds (en combate, espera a que termine) |
| `/trb off` / `on` | Desactiva o activa los binds en este personaje |
| `/trb set <rol> spell:<id>` | Fuerza un hechizo para un rol en este personaje |
| `/trb set <rol> item:<id>` | Fuerza un objeto (poción, venda, montura) |
| `/trb set <rol> none` | Vuelve al hechizo por defecto de la clase |
| `/trb mouse <perfil>` | Cambia de ratón: `g502x` o `generic5` |
| `/trb setup` | Lista las teclas a asignar en el software del ratón |
| `/trb hud` | Muestra u oculta el visor en pantalla |
| `/trb hud swap` | Intercambia en el visor el grupo del teclado y el del ratón |
| `/trb minimap` | Muestra u oculta el botón del minimapa |
| `/trb welcome` | Vuelve a abrir el panel de bienvenida |
| `/trb check` | Abre una ventana con lo que el juego responde a lo que TiboRoleBind necesita (funciones que existen, árbol detectado, tus atajos de movimiento, teclas calibradas…), para copiarla entera en un informe. Solo fuera de combate |
| `/trb debug` | Escribe en el chat el estado interno: teclas aplicadas, combate, visor y errores |

Los roles `potion` y `mount` (y `self_heal_ooc` en el pícaro) empiezan vacíos. A `potion` y `self_heal_ooc` hay que darles un objeto: arrástralo desde las bolsas a la pestaña Roles, o usa `/trb set` con su ID (aparece en su página de Wowhead Forever). A `mount`, arrastra la montura desde la colección de monturas del juego a la pestaña Roles: queda como la macro del rol, `/cast <montura>`; una montura que sea un objeto de las bolsas vale igual que los demás objetos.
