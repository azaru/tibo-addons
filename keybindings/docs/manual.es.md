# RoleBind: manual

Addon para WoW Forever (Interface 16001) que asigna teclas por **roles** (interrupt, stun_main, builder…) y las aplica a cualquier clase como *override bindings*, sin tocar los binds del jugador. Licencia: GPL-3.0-or-later.

Estado: 0.1.0, beta. Ratones: Logitech G502 X Plus y genérico de 5 botones. Teclados: Español ISO, inglés de EE. UU. (ANSI), inglés del Reino Unido (ISO), francés (AZERTY) y alemán (QWERTZ). Dentro del juego se ha probado en muy pocos personajes; lo pendiente está en la [checklist de pruebas](test-checklist.es.md).

Otros addons: RoleBind aparece en el menú de addons del minimapa y en las opciones del juego (una página con un botón que abre su ventana). Si tienes una barra de tipo "broker" (Titan Panel, textos de datos de ElvUI) sale en ella como lanzador, y si tienes Masque puedes cambiar el aspecto de los iconos del visor desde Masque (grupo "RoleBind"). Para autores de addons hay una API pública en [docs/api.md](api.md); cómo se eligió está en [docs/research-phase8.md](research-phase8.md).

El criterio de la plantilla y de qué habilidad va en cada rol está contrastado con guías y fuentes en [docs/research-phase5.md](research-phase5.md). La investigación anterior está en [docs/research-phase1.md](research-phase1.md) (API, Pícaro, Paladín) y [docs/research-phase4.md](research-phase4.md) (resto de clases, reparto de roles propuesto, macros por actitud del guerrero y forma del druida, y límites conocidos como las habilidades de mascota).

## Instalación

1. Localiza la carpeta de AddOns de Forever. Según las fuentes es `_forever_/Interface/AddOns/` dentro de la instalación de World of Warcraft (sin confirmar; es la carpeta donde ya tengas otros addons de Forever):
   - Windows: `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`
   - macOS: `/Applications/World of Warcraft/_forever_/Interface/AddOns/`
2. Copia dentro la carpeta `RoleBind` del repositorio, de modo que quede `…/AddOns/RoleBind/RoleBind.toc`.
3. Reinicia el juego (o `/reload` si ya estaba instalado) y activa RoleBind en la lista de addons.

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

`/rolebind setup` y la pestaña Ratón enseñan esta misma lista. Ojo: la plantilla usa la rueda para `interrupt` y `stun_main`, así que mientras RoleBind esté activo la rueda deja de hacer zoom.

## Primer arranque

La primera vez que carga el addon en la cuenta aparece un panel de bienvenida: explica que RoleBind gestiona unas teclas por rol sin modificar las tuyas, deja elegir teclado y ratón y, si la plantilla usa la rueda, ofrece "Dejar la rueda para el zoom" (quita de la plantilla de la cuenta las entradas de la rueda; se puede deshacer en la pestaña Compartir). Se vuelve a abrir con `/rolebind welcome`.

## Ventana (`/rolebind`)

Los textos salen en español si el cliente está en español (esES o esMX) y en inglés en el resto. En la cabecera están las cinco pestañas. La ventana se abre con `/rolebind` o con el botón del minimapa.

**Teclado**. Cada tecla asignada enseña el icono del hechizo que le toca a tu personaje. El borde dice el estado: verde = asignada, rojo = rol sin hechizo en este personaje (con una marca `!`), gris = libre; las teclas que no se pueden usar salen más oscuras.

- **Asignar**: pulsa una tecla (queda con borde dorado) y después un rol de la paleta de abajo. También puedes arrastrar el rol encima de la tecla. Un segundo clic en la tecla la deselecciona.
- **Buscar un rol**: sin ninguna tecla seleccionada, pulsar un rol de la paleta selecciona la tecla o el botón donde está, cambiando de pestaña si hace falta.
- **Panel de la derecha**: enseña la tecla seleccionada, su rol, el hechizo, la descripción y, si no hay hechizo, el motivo. Desde ahí se cambia el **objetivo** (normal, tú o el foco) y se **quita** la asignación. El clic derecho sobre la tecla también la quita.
- **Capa**: Ninguna / Shift / Ctrl / Alt eligen qué capa se ve y se edita.
- **Paleta**: los roles van en tres grupos (rotación, reacción, defensa y utilidad). El rol de la tecla seleccionada sale resaltado.
- **Teclado: …**: cambia de distribución (Español ISO, inglés de EE. UU. ANSI, inglés del Reino Unido ISO, francés AZERTY, alemán QWERTZ). La primera vez se elige según el idioma del juego: Español ISO con el cliente en español, AZERTY en francés, QWERTZ en alemán, EE. UU. en el resto. Vale para toda la cuenta. Solo cambia el dibujo y las etiquetas; las letras y los números funcionan igual en todas. Se da por hecho que el juego nombra cada tecla por la letra que escribe (no se encontró ninguna fuente que lo diga), así que en AZERTY y QWERTZ las letras se dibujan donde están en ese teclado. La plantilla por defecto sigue al teclado: en AZERTY usa `A` y `W` donde QWERTY tiene `Q` y `Z`, para no caer sobre las teclas de movimiento (ZQSD), y en QWERTZ usa `Y` en lugar de `Z`. Al cambiar de teclado, una plantilla que siga siendo la de por defecto se cambia sola a la del teclado nuevo; si ya la has tocado, se queda como está. En AZERTY la fila de números no tiene nombre hasta que la calibras, porque no se sabe cómo la llama el juego: los roles de `1` a `5` necesitan que les des tecla.
- **Editando: todos los personajes / este personaje**: debajo del dibujo (también en la pestaña Ratón). En "todos los personajes" los cambios van a la plantilla de la cuenta, como siempre. En "este personaje" asignar, quitar o cambiar el objetivo de una tecla se guarda como una diferencia solo para ese personaje; el resto de la plantilla sigue viniendo de la cuenta. Las teclas con diferencia llevan una barra azul en el borde izquierdo, y el panel de la derecha dice qué tiene la cuenta en esa tecla y ofrece "Usar la tecla de la cuenta". "Descartar diferencias (n)" las quita todas (pide un segundo clic). Si editas la cuenta en una tecla donde este personaje tiene diferencia, el cambio vale para los demás y la ventana lo avisa.
- **En el juego: …**: el panel de la derecha enseña qué hace esa tecla en tus atajos propios (por ejemplo el zoom en la rueda), que es lo que RoleBind tapa mientras esté asignada.
- **Calibrar teclas**: para las teclas cuyo nombre en WoW no se conoce (los signos de puntuación; en el español, `º ' ¡ ` + ñ ´ ç < , . -`). La calibración se guarda aparte para cada distribución. Actívalo, pulsa la tecla en el esquema y después la tecla física. Se guarda a nivel de cuenta.

**Ratón**. Silueta de un ratón vista desde arriba, con un marcador por botón y una línea hasta su etiqueta; funciona igual que el teclado. La silueta es genérica y las posiciones aproximadas (están tomadas del dibujo de G HUB). Arriba a la derecha, el botón cambia de perfil de ratón; debajo del dibujo aparece lo que hay que asignar en G HUB.

**Roles**. Lista de los 25 roles (27 en cazador y brujo, que añaden "Mascota ataca" y "Mascota vuelve": mandan a la mascota contra tu objetivo o la llaman, no tienen tecla por defecto y se asignan como cualquier otro rol desde la fila "Mascota" de las pestañas Teclado y Ratón) con lo que lanza cada uno en este personaje y, a la derecha de cada fila, la tecla o el botón donde está (`M5`, `Up` y `Dn` para la rueda, `S-` delante para Shift). Al pulsar un rol se ve su descripción, la lista de hechizos por defecto de la clase (en gris los que no conoces) y tres formas de cambiarlo:

- pulsar uno de los iconos de "Usar otro hechizo" (son los hechizos de la tabla de la clase que el personaje conoce);
- arrastrar un hechizo del libro o un objeto de las bolsas a la caja (así se eligen la poción y la montura);
- "Volver al valor de la clase".

El mago y el paladín tienen debajo de la lista el botón "Árbol de talentos". En automático RoleBind usa el árbol donde tengas más puntos; pulsándolo se fuerza Arcano, Fuego o Escarcha (Sagrado, Protección o Reprensión). Sirve para los casos en que el hechizo correcto no depende de un talento: el mago de Fuego usa Fireball como generador y el paladín de Protección mantiene Seal of Fury. Si la detección no funciona en Forever el botón dice "sin detectar" y la tabla se comporta como antes, así que entonces hay que elegirlo a mano. El resto de clases no lo necesita: sus diferencias por rama ya salen de qué talentos conoces. Las otras siete clases tienen el mismo botón con sus tres árboles, pero en ellas no cambia ninguna tecla de RoleBind: solo sirve para pasarle el árbol a Hekili Forever (ver General). En el druida, "Feral" le pasa a Hekili su árbol de gato; el de oso (`guardian`) se elige con `/hekili spec guardian`.

Debajo de la lista, el pícaro tiene un botón "Daga en la mano principal" y el guerrero "Escudo equipado". En automático RoleBind mira lo que llevas puesto y se actualiza al cambiar de arma (fuera de combate); pulsando el botón se fuerza a sí o a no. Los hechizos que exigen esa arma (Ambush; Shield Bash, Shield Block, Shield Wall, Shield Slam) solo se usan si la tienes. Si cambias de arma en combate, los binds no cambian hasta que el combate termina.

**Macro de cada rol**. Debajo, una caja enseña la macro que RoleBind usa para ese rol (por ejemplo `/targetenemy`, `/startattack` y `/cast Sinister Strike` en el builder del pícaro). Puedes editarla y pulsar "Guardar macro": desde ese momento la tecla usa tu texto tal cual, en ese personaje. Ejemplo para que el builder lance Riposte cuando esté disponible:

```
/targetenemy [noharm][dead]
/startattack [nostealth]
/cast Riposte
/cast Sinister Strike
```

- Tu macro sustituye todo lo que RoleBind genera para ese rol: objetivo automático, autoataque, cambios por actitud, forma o sigilo y el objetivo "foco" de la tecla. Lo que quieras conservar, déjalo escrito.
- Máximo 255 caracteres, el límite del juego. No gasta huecos de macro.
- El visor enseña el icono del primer hechizo de la macro que se pueda lanzar en ese momento (Riposte cuando se activa, Sinister Strike el resto del tiempo).
- Elegir un hechizo u objeto para el rol, o "Volver al valor de la clase", quita tu macro.

La elección es por personaje y se marca con `*`. Si eliges un hechizo a mano en un rol del guerrero o del druida, deja de cambiar por actitud, forma o sigilo.

**Compartir**. *Exportar* escribe la plantilla en la caja de texto como una sola línea y la deja seleccionada (Ctrl+C para copiar, Cmd+C en macOS). Para importar, pega una línea en la caja y pulsa *Importar*: sustituye la plantilla entera. Si alguna entrada no se entiende o dos usan la misma tecla, no se cambia nada y el chat dice por qué. Solo viaja la plantilla; la calibración y las elecciones de hechizo de personaje no. Exportar incluye las diferencias de teclas de este personaje; importar sustituye solo la plantilla de la cuenta y avisa si el personaje conserva diferencias encima. Debajo, "Atajos del juego tapados por RoleBind" lista tus propios atajos del juego que están en una tecla que RoleBind usa (por ejemplo `1  Botón de acción 1` o `Up  Acercar cámara`): no hacen nada en esa tecla mientras RoleBind está encendido y vuelven al apagarlo. Caben 36; si hay más, dice cuántos faltan.

*Restaurar plantilla anterior* deshace la última importación, el último restablecimiento de la plantilla, "Dejar la rueda para el zoom" o el último "Descartar diferencias". Guarda un solo nivel: pulsarlo otra vez vuelve a donde estabas.

**General**. Los ajustes que no son de una tecla concreta, en dos bloques:

- *Este personaje*: encender o apagar las teclas de RoleBind, mostrar u ocultar el visor en pantalla y recolocar el visor en su sitio por defecto.
- *Toda la cuenta*: "Cursor primero" (los cortes, el control largo y los hechizos amistosos van a la unidad bajo el cursor), el orden de los grupos del visor (teclado y ratón, o al revés para zurdos), mostrar u ocultar en el visor las teclas de movimiento, el tamaño del visor (80, 100, 120 o 140 %), su opacidad (100, 80, 60 o 40 %), "Solo en combate" (el visor se oculta fuera de combate), "Hekili Forever" (si tienes ese addon, el visor rodea con un anillo que late la tecla del hechizo que recomienda a continuación: azul para la rotación, rojo para un corte y verde para una defensiva, mientras Hekili los enseñe en sus pantallas separadas de cortes y defensivas, que es como viene; sin él, el botón dice "No instalado"; además, al elegir a mano un árbol de talentos en la pestaña Roles, RoleBind se lo pasa a Hekili, y volver a "automático" no lo deshace: para eso está `/hekili spec`), "Próximos hechizos" (la pestaña Roles dice, bajo lo que lanza un rol, qué hechizo de la clase lo ocupará después y a qué nivel, por ejemplo "Nivel 44: Hammer of Wrath"), la rueda del ratón normal o invertida (para sistemas que la informan al revés, como macOS con desplazamiento natural), mostrar u ocultar el botón del minimapa y restablecer la plantilla de teclas por defecto (pide un segundo clic para confirmar).

**Botón del minimapa**. Un botón redondo con el icono de una llave en el borde del minimapa, como los de otros addons: clic izquierdo abre la ventana, clic derecho muestra u oculta el visor y arrastrándolo se mueve alrededor del minimapa. Se oculta desde la pestaña General o con `/rolebind minimap`.

Los cambios de la plantilla valen para todos los personajes de la cuenta, salvo los hechos en "Editando: este personaje". No hay deshacer paso a paso; sí se puede restaurar la plantilla anterior desde la pestaña Compartir.

La ventana se dibuja solo con texturas planas y bordes de un píxel, sin ficheros de imagen. En [docs/preview](preview) hay una previsualización de las pestañas Teclado, Ratón, Roles y General generada fuera del juego con [tools/preview.lua](../tools/preview.lua): carga el addon contra una imitación de la API de WoW y dibuja las posiciones que calcula. Sirve para ver solapes y alineación, no el aspecto real: los cuadrados de color hacen de iconos y las fuentes no son las del juego.

## Huecos libres

Además de los 19 roles con función hay seis huecos libres ("Libre 1" a "Libre 6"). No significan nada por sí mismos: sirven para dar tecla a las habilidades de cada clase que no encajan en ningún rol.

- Cada clase los trae rellenos con las habilidades sin rol más usadas según las guías de Forever. En el pícaro, por ejemplo: Shank, Ghostly Strike, Death Mark, Premeditation y Distract. La tabla completa y las fuentes están en [docs/research-phase5.md](research-phase5.md).
- Cada personaje puede poner otra cosa: en la pestaña Roles, selecciona el hueco y elige un hechizo, arrastra uno del libro o un objeto, o escribe una macro.
- En la plantilla por defecto, Libre 1 está en `F` y el resto en `5`, `T`, `G`, `X` y `Z`, que son las mejores teclas que quedaban libres según las guías de atajos. Si ya tenías una plantilla guardada, se añaden solos en esas teclas siempre que no las tuvieras ocupadas.
- Un hueco cuya habilidad no tengas aprendida no ocupa la tecla: sigue haciendo lo que haga en el juego.

## Raciales

No hay un rol "racial": cada habilidad racial va en el rol de su función y es el último candidato de ese rol, es decir, se usa cuando la clase no tiene nada aprendido para él.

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

Si la clase ya llena ese rol, la racial pasa a un rol que en ese personaje esté vacío y tenga tecla, para no quedarse sin ninguna. El criterio:

1. Primero busca entre los roles de su mismo tipo, empezando por la tecla más accesible. Las raciales de reacción (Will of the Forsaken, Stoneform, Escape Artist, War Stomp, Skysight) prueban corte, aturdir, control rápido, defensa menor, pánico, defensa mayor, movilidad y control largo. Las ofensivas (Blood Fury, Berserking) prueban CD ofensivo, área, DoT, beneficio, apertura, remate y generador. Las de utilidad (Shadowmeld, Perception, Cannibalize, Walk On Air) prueban utilidad y autocura.
2. Si no hay ninguno vacío, prueba los huecos libres, del 1 al 6.
3. Si tampoco, prueba los roles de los otros tipos. Las raciales de utilidad no dan este paso: no ocupan teclas de combate y se quedan sin tecla.
4. Nunca ocupa poción ni montura. Si no queda ningún rol vacío con tecla, la racial se queda sin tecla.

La tecla de una racial recolocada puede cambiar al subir de nivel: cuando aprendes el hechizo del rol que ocupaba, la racial salta al siguiente rol vacío. Si la has puesto tú a mano en algún rol, no se mueve ni se duplica. Para elegir tú el sitio, en la pestaña Roles puedes ponerla en cualquier rol (aparece entre los iconos de "Usar otro hechizo") o juntarla con otro hechizo en la macro del rol. El orden es una elección de diseño. El botón G10 (junto al clic izquierdo, el lejano), que antes tenía la racial, queda libre en la plantilla por defecto. El reparto es una elección de diseño.

**Varita.** Sacerdote, mago y brujo la tienen en "Libre 6" (tecla `Z`): con un enemigo vivo seleccionado dispara la varita (`/cast !Shoot`, que no la corta al repetir la tecla) y sin él lanza el hechizo que ya tenía ese hueco. Los disparos de arco, arma de fuego o arrojadiza de guerrero y pícaro no están incluidos.

## Visor en pantalla

Mientras juegas, un panel pequeño enseña un icono por cada tecla asignada, en dos grupos: a la izquierda las teclas colocadas como en el teclado, a la derecha los botones del ratón colocados como en el ratón. Para zurdos, "Orden del visor" en la pestaña General (o `/rolebind hud swap`) intercambia los dos grupos; vale para toda la cuenta. Las teclas con las que te mueves (las que tengas asignadas en el juego a avanzar, retroceder, girar y desplazarte de lado) aparecen como casillas vacías y tenues, solo para ver dónde descansa la mano; si RoleBind usa una de ellas, se ve su icono. Se quitan con "Teclas de movimiento" en la pestaña General. Cada icono lleva la etiqueta de su tecla (en el G502 X, los nombres de G HUB: `M4` y `M5` para los laterales del pulgar, `Up`/`Dn` para la rueda, `Mid` para el clic de rueda, `G7`/`G8` para la inclinación, `G5`, `G10`, `G11` y `Rear` para el de detrás de la rueda).

- El icono es el del hechizo que saldría **ahora**: cambia al entrar en sigilo o al cambiar de actitud o forma.
- Al pulsar una tecla de RoleBind, el borde de su icono destella en dorado durante 0,3 segundos. Marca la pulsación, no que el hechizo haya salido.
- Sale en gris si no puedes lanzarlo (fuera de sigilo, en otra actitud…) y con el barrido de reutilización encima.
- Se tiñe de azul si solo te falta maná, ira o energía, como en las barras del juego.
- Se tiñe de rojo si el hechizo no alcanza a tu objetivo. Sin objetivo, o con hechizos sin alcance, se ve normal. El gris y el azul tienen preferencia sobre el rojo.
- Tamaño, opacidad y "Solo en combate" se ajustan en la pestaña General. Con "Solo en combate" el visor puede figurar como visible y no verse hasta que empiece una pelea.
- Al mantener Shift, Ctrl o Alt enseña esa capa: las teclas que tienen algo en esa capa cambian de icono, las que no lo tienen siguen enseñando el suyo, y aparecen las que solo existen en esa capa (por ejemplo la montura en Shift+Z).
- Se mueve arrastrando el texto "RoleBind" de su esquina; la posición se guarda por personaje y no puede quedar fuera de la pantalla. Los iconos no capturan el ratón.
- Se oculta y se muestra con `/rolebind hud`, desde la pestaña General o con el clic derecho en el botón del minimapa.

En combate el juego puede proteger los datos de reutilización. Si rechaza pintarlos, el visor sigue enseñando los iconos sin el barrido y lo avisa una vez en el chat.

## Plantilla por defecto

Pensada para moverse con WASD y ratón de diestro (es una elección de diseño, no una medición):

| Dónde | Roles | Por qué |
|---|---|---|
| Pulgar detrás / delante | builder / finisher | Lo que más se pulsa, sin soltar ningún dedo de movimiento. Cuál de los dos es más cómodo depende del agarre |
| Rueda arriba / abajo | interrupt / stun_main | Reacciones rápidas; `Shift+rueda arriba` corta al foco |
| Clic de rueda, G5 (fondo del pulgar) | defensive_minor, panic | Reacciones menos frecuentes |
| Q, E, R, F | opener, cc_quick, aoe, Libre 1 | Junto a WASD. Libre 1 lleva la habilidad sin rol más usada de cada clase (Shank en el pícaro) |
| 1, 2, 3 | cd_offensive, dot, maintain_buff | Pulsaciones planificadas |
| V, C, Shift+Z | defensive_major, self_heal_ooc, mount | Poco frecuentes |
| 4 | utility | Rol situacional |
| 5, T, G, X, Z | Libre 2 a Libre 6 | Las mejores teclas que quedaban, de más a menos cómoda |
| Inclinar rueda (G7, G8), G11 | mobility, cc_long, potion | Botones incómodos para lo que se pulsa poco |

La plantilla guardada no cambia sola al actualizar el addon. Para cargar la nueva, usa "Plantilla de teclas" en la pestaña General (pierdes los cambios que hubieras hecho en la tuya).

## Macros que genera

Todas las teclas de RoleBind pulsan un botón invisible propio que ejecuta una macro escrita por el addon. Siguen lo que recomiendan las guías de macros de Forever; las fuentes y lo que se ha dejado fuera están en [docs/research-phase6.md](research-phase6.md). Lo que puede llevar cada una:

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

La macro exacta de cada rol se ve, y se puede cambiar, en la pestaña Roles. Si una macro pasara de 255 caracteres, RoleBind se queda solo con la línea del hechizo.

## Avisos al aprender hechizos

Cuando aprendes un hechizo o gastas un punto de talento y eso cambia lo que lanza una tecla, RoleBind lo dice en el chat, una línea por tecla: `V (Defensa mayor) ahora lanza Divine Shield.` No avisa al entrar al juego, ni por los cambios que haces tú en la ventana, ni al cambiar de arma.

## En combate

El juego no deja cambiar teclas en combate, así que RoleBind espera a que termine. Mientras espera:

- lo dice una vez en el chat ("in combat: binds will be applied when combat ends");
- la ventana lo avisa en rojo en la cabecera;
- si todavía no se ha aplicado nada en la sesión (por ejemplo tras un `/reload` en mitad de una pelea, o si el personaje se queda atascado en combate), el visor aparece igualmente con los iconos en gris y el título "RoleBind: esperando a salir de combate".

Al entrar al juego las teclas se aplican en el primer instante, sin esperar, por si el juego todavía lo permite en ese momento aunque estés en combate.

## Si algo no funciona

RoleBind escribe en el chat, en rojo y una sola vez, cualquier error interno ("RoleBind error ..."), tengas o no activados los errores de Lua. `/rolebind debug` resume el estado: si las teclas están activadas, cuántas se han aplicado, si el juego te considera en combate (en combate no se puede aplicar nada: se aplica al salir), dónde está el visor y la lista de errores de la sesión. Con ese texto se puede saber qué falla.

## Comandos

| Comando | Qué hace |
|---|---|
| `/rolebind` | Abre o cierra la ventana |
| `/rolebind list` | Lista en el chat cada tecla con su rol y el hechizo resuelto |
| `/rolebind apply` | Vuelve a aplicar los binds (en combate, espera a que termine) |
| `/rolebind off` / `on` | Desactiva o activa los binds en este personaje |
| `/rolebind set <rol> spell:<id>` | Fuerza un hechizo para un rol en este personaje |
| `/rolebind set <rol> item:<id>` | Fuerza un objeto (poción, venda, montura) |
| `/rolebind set <rol> none` | Vuelve al hechizo por defecto de la clase |
| `/rolebind mouse <perfil>` | Cambia de ratón: `g502x` o `generic5` |
| `/rolebind setup` | Lista las teclas a asignar en el software del ratón |
| `/rolebind hud` | Muestra u oculta el visor en pantalla |
| `/rolebind hud swap` | Intercambia en el visor el grupo del teclado y el del ratón |
| `/rolebind minimap` | Muestra u oculta el botón del minimapa |
| `/rolebind welcome` | Vuelve a abrir el panel de bienvenida |
| `/rolebind debug` | Escribe en el chat el estado interno: teclas aplicadas, combate, visor y errores |

Los roles `potion` y `mount` (y `self_heal_ooc` en el pícaro) empiezan vacíos: hay que darles un objeto con `/rolebind set`. El ID del objeto aparece en su página de Wowhead Forever.
