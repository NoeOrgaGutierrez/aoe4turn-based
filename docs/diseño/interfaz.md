# Interfaz: HUD, paneles y respuesta visual

Todo lo que el jugador ve y toca fuera del mapa: recursos, turno, paneles de selección y de edificio, botones de
órdenes y la animación del turno.

## Iconos en vez de texto (Noe, 27 dic 2026)

Lo que se puede decir con un **icono y un número al lado** no se escribe. Al dejar el ratón sobre un icono sale su nombre.

- `IconText` pinta un texto en el que `{clave}` es el icono `ui/<clave>`; quien calcula el texto (`SelectionSummary`, `CombatTip`,
  `Hud.villagers_text`, `FightLog`...) devuelve la cadena con las claves. `IconText.iconize` hace lo mismo con las descripciones de
  `data/`: «un 20 % más de madera» sale con el icono; los nombres («Hachas de piedra») no se tocan. Tests: `tests/test_icon_text.gd`.
- Iconos: vida `life`, ataque `attack`, alcance `range`, casillas por turno `speed`, turnos `turn`, sin órdenes `alert`,
  baja `death`, edad `age` (con número romano), equipo `rally`, construyendo `repair`, curar `cure` (cruz verde, con el tanto por ciento por turno).
- Curar: al pasar por un herido con un curandero elegido sale lo que recupera y cuántas figuras vuelven, o por qué no se puede. Al curar
  suben cruces verdes sobre la tropa, en los dos modos.
- Tropa seleccionada: vida, ataque y alcance en una fila; lo que hace, como icono junto al nombre.
- Edificio seleccionado que dispara (tiene `defense`, está terminado y en pie), propio o ajeno: la misma fila de vida, ataque
  y alcance, y un aro en el suelo que rodea justo las casillas a las que llega (`Defensas.reach_rect`). El aro tiene
  forma de rombo porque el alcance se cuenta en casillas desde la huella. Verde en los propios, rojo en los enemigos y amarillo en los aliados.
- Al entrenar, la ayuda del botón da vida, ataque, alcance y casillas por turno de esa tropa, con las mejoras ya contadas, y lo que
  tarda junto al coste.
- Atacar: «Tú ⚔ 8, Enemigo ⚔ 6» es lo que se quita cada bando por turno; debajo, los turnos hasta llegar y hasta que cae.
- «Mejoras», «Rendirse», «Saltar», «Repetir» y «Combates» son botones solo con icono.
- Siguen con palabras los nombres, los avisos, las explicaciones de reglas y los menús.

## Lo que pasa en todo el imperio (Noe, 30 dic 2026)

La HUD da la misma información que Age of Empires IV y Rise of Nations, adaptada a los turnos. Los recuadros que flotan sobre
el mapa comparten aspecto (`HudStyle`).

- **En marcha** (`EmpireQueue`): bajo el ejército, un icono por cada clase de tropa, mejora u obra en marcha en cualquier edificio, con cuántas van
  (×N), el avance y los turnos hasta la primera; «–» es una obra sin nadie. Lo que antes acaba va primero. Un clic selecciona el
  edificio y lleva la cámara; otro, al siguiente. Para cancelar, la cola del edificio.
- **Grupos de control** (`GroupBar`): encima de la placa de la civilización, una pestaña por grupo hecho, con su número, la tropa
  más numerosa, cuántas son y su vida. Clic: los selecciona; dos veces seguidas, lleva la cámara (igual que las teclas).
- **Novedades del turno** (`TurnNews`): encima del minimapa, al acabar la animación: edificios perdidos, bajas y ataques (rojo), enemigos
  abatidos, mejoras, obras, y tropas terminadas (verde). Clic: lleva al sitio; otro, al siguiente. «Sin objetivo 2» y «Orden
  anulada 1» (rojo) son las unidades a las que hay que volver a mandar algo (`StaleOrders`). «En peligro 2» (rojo) son
  los grupos de aldeanos con un enemigo cerca, que no se apartan solos (`economia.md`). Hasta 7 líneas y «y N más». Duran hasta terminar el turno.
  Donde te han hecho daño sale un aro rojo en el minimapa, que late 3 segundos.
- **Queda fuera un jugador** (`FallenBanner`; Noe, 30 dic 2026: no bastaba con la calavera de la lista): aviso grande arriba en el centro, con la
  calavera, su nombre y su color, 6 segundos, y un sonido. Sale al acabar la animación, no tapa los clics, y dice si se ha rendido. La
  primera línea de las novedades lo recuerda hasta terminar el turno (en rojo si era un aliado). También al mirar una partida entre máquinas y
  cuando alguien se rinde en red. Con el último rival sale directamente la pantalla final. Tests: `tests/test_fallen_banner.gd`.
- **Jugadores**: color, nombre, edad y **puntuación** (`Score`), que se actualiza al empezar el turno. Puntos = economía (recogido / 10) +
  ejército (coste de las tropas vivas / 10, y 10 por cada enemigo matado) + imperio (coste de edificios en pie y mejoras / 10, y 100 por era).
  Pesos en `score` de `data/game_config.json`. No decide quién gana. El desglose solo se ve en el propio: el de los demás diría lo que esconde la niebla.
- **Turno** de la partida sobre el minimapa, y botón de **menú** arriba a la derecha (lo mismo que `Esc`).
- **Recursos**: encabezados de aldeanos y de cambio por turno; lo que sube va en verde y lo que baja, en rojo. En la fila de población, cuántos
  grupos de aldeanos construyen.
- **Selección**: a la izquierda, con barra de vida bajo el retrato, y la cola debajo; las acciones, a su derecha (6 por fila). Con varios
  tipos seleccionados, un clic en uno se queda solo con esas tropas.
- Tests: `tests/test_hud_empire.gd`.

## Tamaño según la pantalla (Noe, 29 dic 2026)

La interfaz está dibujada para 1920×1080. En una ventana más grande se amplía todo, interfaz, mapa y cursor, para que se vea
igual de grande: ×1,25 en 1440p y ×2 en 4K (`UiScale`, a saltos de 0,25, según el lado más justo de la ventana; se recalcula al
cambiarla de tamaño). Por debajo de 1080p no encoge. Tests: `tests/test_ui_scale.gd`.

## Principios del rediseño (#182, parte 1)

- Simple y elegante: pocos elementos, iconos antes que texto, márgenes constantes, una paleta (un solo tono
  carbón oscuro liso con filete dorado apagado, como el RTS de referencia; el dorado marca lo importante: "Terminar turno") y una tipografía. Paneles y botones son planos (sin texturas); el tema vive en `assets/ui/theme.tres`.
- Sin barra superior ni indicador de turno (cambio pedido en #182): los recursos viven en una columna abajo a la
  izquierda de la barra inferior (ver más abajo). "Terminar turno" es un icono dorado (triángulo con barra, tooltip "Terminar turno") a la izquierda del minimapa, abajo a la derecha.
  Si queda algo por ordenar pasa a ser un «!» que lleva hasta ello, y debajo sale un segundo botón, con el icono de terminar, que pasa el turno igualmente.
  Sin nada por ordenar, en ese sitio sale el de **avanzar hasta que pase algo** (dos triángulos; un cuadrado naranja mientras avanza, para dejarlo; `turnos.md`).
  Encima de «Terminar turno» sale el de **deshacer el último movimiento** (flecha hacia atrás) cuando se puede (`turnos_por_orden.md`).
  No hay selector de velocidad: la animación va siempre a ritmo normal.
- Minimapa (parte 2): esquina inferior derecha (320×160), con el icono de "Terminar turno" a su izquierda, siempre visible. Dibuja el mapa como un rombo
  (igual que la vista isométrica) con terreno, niebla (sin explorar = vacío, recordado = oscurecido), recursos
  conocidos, edificios y unidades propias (unidades solo en casillas visibles) con el color del jugador, y un
  rectángulo con la vista de la cámara. Clic o arrastre con el botón izquierdo centran la cámara en ese punto
  (limitado al mapa); los clics en el minimapa no llegan al mapa. Se repinta al cambiar el estado (turno) y el
  rectángulo, al mover la cámara. Conversión en `MinimapMath`, con tests.
- Panel de selección (parte 3): ya no flota en el centro: es la cabecera del panel de la derecha de los recursos (ver "Órdenes"). Con algo seleccionado
  muestra retrato (84×84: el modelo 3D de esa tropa o edificio, con la civilización, la edad y el color de su dueño), nombre (dorado), una línea de estado y, según el caso, una barra de avance (obra del
  edificio o encargo en cabeza de la cola) o, con varias unidades, un icono con "×N" por tipo (el nombre sale al pasar
  el ratón). Sin selección el panel se oculta (queda el mapa libre). Un edificio manda sobre las unidades. Nombre,
  plural y retrato salen de `data/units.json` y `data/buildings.json` (`name`, `plural`, `portrait`); el resumen se
  calcula en `SelectionSummary`, con tests. Las unidades no tienen vida (no hay combate), así que se muestra su estado
  y carga; "vida" llegará con el combate. El panel de edificio ya no repite retrato y nombre.
- Barra inferior (parte 3): ya no ocupa todo el ancho. Son paneles de 210 de alto, mismo carbón y filete dorado arriba:
  a la izquierda el de recursos (272 de ancho), a su derecha se abre el de **órdenes** (solo con unidades
  seleccionadas), en el centro el de selección y abajo a la derecha "Terminar turno" y el minimapa. Entre medias se ve
  el mapa. Los clics en los paneles no llegan al mapa. El panel de edificio ocupa el sitio de las órdenes.
- Órdenes (parte 3): un solo panel a la derecha de los recursos con la selección a la izquierda y las acciones a la derecha, **todas como iconos** de 44×44 en cuadrícula (los de tropas y edificios enseñan el modelo de tu civilización y edad) (el nombre y el coste salen al pasar el ratón): "Mover" (icono `ui/move`), con un explorador "Exploración automática" (icono `ui/explore`, una brújula; en un grupo mixto solo afecta a los exploradores); con aldeanos, un icono por edificio; sin nada seleccionado el panel no sale; con un edificio, entrenar, punto de reunión, y cancelar obra; los encargos van aparte, en la franja «En cola». El estado ("Inactivo", obra) lo da la cabecera de selección. Así el panel mide siempre lo mismo. Con unidades
  propias seleccionadas, al pasar el ratón por el mapa se ve la **ruta** hasta esa casilla: el tramo de este turno en verde, el
  resto en blanco a rayas, un punto con su número donde acaba cada turno y «Llega este turno» o «Llega en N turnos» (`GameSession.preview_group`; en
  un grupo, la de la unidad que más tarda; cuenta las paradas junto a soldados enemigos a la vista). Al apuntar se marca
  además el puesto en el que quedará cada tropa: amarillo con una espada las de delante, azul con un arco las de detrás. Sobre
  un enemigo sale en su lugar el resultado del ataque. Con "Mover", el siguiente clic
  izquierdo en el mapa da la orden (un recurso, obra o granja hace su acción: recolectar, ayudar a construir, cultivar).
  Clic derecho o `Esc` cancelan el modo. El clic derecho directo sobre el mapa sigue dando la orden.
  **Orientar**: con tropas elegidas, clic derecho mantenido (o «Mover» y clic izquierdo mantenido) y arrastrar 24 px o más. Una flecha amarilla
  dice hacia dónde mirarán y se ve el puesto de cada una; la orden se da al **soltar**. Con `Mayús`, corto o arrastrando, se encola. `Esc` o el otro botón lo dejan sin dar la orden.
- Columna de recursos (parte 3): abajo a la izquierda, una fila por recurso (comida, madera, oro, piedra) con icono,
  reserva, cuántos **grupos** de aldeanos lo recogen (órdenes activas; la granja cuenta como comida; `HandWork.count`, con test)
  y variación neta estimada de la reserva en la siguiente resolución (simulación de una copia del estado, sin alterar
  la partida; `GameSession.forecast_stock_delta`, con test). En multijugador es una estimación según las órdenes
  conocidas. Debajo, la población "actual/máxima" (se pone roja al llegar al
  máximo). A su lado, cuántos grupos están **construyendo** y, debajo, una línea si alguno
  espera a que se vaya un enemigo o está a salvo (`Hud.villagers_text`). La cámara empieza centrada en la base del jugador. El nombre sale al pasar el ratón. Las órdenes y el panel de edificio empiezan a su derecha.
- **Ir a quien trabaja**: el icono y la reserva de cada recurso son un botón. Cada pulsación selecciona un grupo de los que trabajan en él y lleva
  la cámara; otra, al siguiente (`HandWork.next_in`). Así mover gente de un recurso a otro son dos clics: el recurso y el sitio nuevo. El
  cuadro de información de un recurso del mapa dice cuántos grupos trabajan en él.
- **Ejército** (`ArmyPanel`): arriba a la izquierda, una fila por tipo de tropa militar con su retrato, cuántas hay, una barra con la vida
  que les queda entre todas, las que están sin órdenes (icono de aviso) y las que se entrenan (+N); el nombre sale al pasar el ratón. Un clic en la fila las selecciona a todas
  y la cámara no se mueve. El título (estandarte y total) pliega y despliega el desglose. Sin tropas ni encargos no sale.
- Panel de órdenes en cuadrícula (parte 4): una sola cuadrícula de botones de 44×44 con icono (`OrderGrid` / `OrderButton`), pintada
  a partir de `OrderList.for_selection`, que lee el estado y `data/` (sin nodos, con tests). Con aldeanos, «Avanzar de era»
  (`epocas.md`) y un botón por edificio construible; explorador: Mover y Exploración automática; centro urbano: entrenar, punto de reunión (informativo: se fija con clic derecho en el mapa);
  obra: cancelar. Ya no existe `BuildingPanel`: todo vive
  en esta cuadrícula, y los botones se actualizan sin recrearse mientras la lista no cambie (el cuadro emergente no parpadea).
- **Marca del ratón**: la casilla bajo el ratón lleva un rombo blanco. Sobre un edificio se marcan las casillas que ocupa (2×2, 3×3...), no un círculo.
- **Información del mapa** (`CombatTip`): al dejar el ratón 0,35 s sobre una tropa enemiga, un edificio del rival, un animal o un
  recurso, o al hacer clic, un cuadro dice qué es: vida, ataque, alcance, contra qué es fuerte o débil, cuánto queda
  y cómo se aprovecha. Con tropas seleccionadas, sobre un enemigo sale antes el resultado de atacarlo (`combate.md`).
- **Construir**: solo con aldeanos seleccionados (Noe, 30 dic 2026), y van ellos. El panel de órdenes enseña lo que se puede construir
  (`OrderList.build_menu`). Si se dejan de seleccionar mientras se coloca, se cancela. Al
  elegir un edificio, una fila informa de cuántos grupos irán, cuántos caben y en cuántos turnos lo acaban (sin botones). Con `Mayús` se
  colocan varios seguidos; al soltarla se deja de construir. Con una obra propia seleccionada, la misma fila dice quién hay. Quién va y a qué
  vuelve después, en `economia.md`.
- **Turnos de una obra** (Noe, 30 dic 2026: que sean los de verdad): siempre los de grupos de 4, nunca los de un aldeano suelto. Antes de
  mandarla (menú, ventana del monumento, reparar), los de un grupo; al colocarla, los de los grupos que irán; en marcha (mapa, obra
  seleccionada y «En marcha»), los que faltan con los que van, contando el camino (`WorkSplit.turns_left`).
- **Aldeanos** (Noe, 30 dic 2026: se mandan a mano): clic en un grupo, doble clic para todos los que se ven o un recuadro (si coge también
  tropas, se queda solo con ellas: `SelectionRules.troops_first`). Clic derecho en un recurso, una granja, una obra o una casilla. La orden
  dura hasta la siguiente. Con el ratón encima, el cuadro de información dice qué hacen.
- **Franja «En cola»**: entre la cabecera y las acciones, sobre fondo oscuro, un icono por encargo (unidad o mejora) con los
  turnos que faltan para que salga, contando los de delante (`OrderList.queue_of`). Clic = cancelar y recuperar el coste.
  Sin tecla rápida, para no quitársela a las acciones. Solo se ve si hay encargos; al aparecer, el panel crece hacia arriba
  y las acciones no se mueven del sitio.
- **Crear sin parar**: flecha (`ui/repeat`) en la esquina del retrato de cada tropa que se puede entrenar, o clic derecho en el retrato, también
  si está apagado por falta de recursos. Encendido, flecha y marco dorados. Reglas en `edificios.md`.
- **Reparar / Quitar ruinas**: botones de un edificio propio en ruinas (iconos `ui/repair` y `ui/cancel`). Reglas en `edificios.md`.
- **Eliminar**: último botón de un edificio propio terminado (icono `ui/cancel`), y `Supr` si no tiene cola. Siempre pide
  confirmación; si no se puede, el botón sale apagado con el motivo. Reglas en `edificios.md`.
- **Poner a salvo / Volver al trabajo**: botón del centro urbano (icono `ui/shelter`, dorado con el aviso dado). El panel de recursos
  dice cuántos hay a salvo, de camino o a punto de salir, y el centro urbano, cuántos tiene dentro. Reglas en `economia.md`.
- Murallas (#227): al elegir el botón de muralla, arrastrar el ratón traza la línea y muestra cada tramo en verde si se
  puede construir o en rojo si no; al soltar se levantan los tramos posibles. Las barreras y torres enseñan su coste y
  requisito de edad en el cuadro emergente. Clic derecho o `Esc` cancela el modo.
- **Exploración activada/desactivada** (#205): el botón `ui/explore` tiene dos aspectos: **activado** (fondo resaltado y
  marco dorado) cuando la selección tiene la orden `explore`, y **desactivado** (normal) si no; se actualiza al cambiar
  la orden. `OrderList` calcula el estado leyendo la simulación (con test); el icono es el mismo.
- **Atajos de órdenes (#228)**: cada botón disponible recibe una tecla única a partir del nombre localizado de la orden,
  unidad o edificio en `data/`; si la inicial está ocupada se usa la siguiente letra libre del nombre. La tecla se ve en
  el tooltip y activa el mismo botón que el ratón. `F1` lista las teclas globales y las órdenes disponibles.
- **Juntar**: botón de las escuadras a medias que caben en una (icono `ui/merge`). Reglas en `unidades.md`.
- **Grupos de control (#228)**: `Mayús+1..9` asigna la selección a un grupo; `1..9` la recupera y una segunda pulsación
  centra la cámara. Solo se guardan unidades propias vivas. Doble clic selecciona todas las unidades propias visibles
  del mismo tipo en pantalla; `Mayús`+clic añade o quita unidades y `Mayús`+arrastrar suma las de la caja.
- **Atajos globales (#228)**: `Intro` termina turno (o lleva a la siguiente tropa sin órdenes; `Mayús+Intro` lo termina siempre y `Ctrl+Intro` avanza hasta que pase algo, ver `turnos.md`), `Ctrl+Z` deshace el último movimiento, `Inicio` centra el
  centro urbano (al repetir, el siguiente) y `Supr` cancela la orden de las unidades, la cola del edificio o su obra; sin nada que cancelar, elimina el edificio. No se usan combinaciones
  `Ctrl+número`, reservadas por el navegador. Los grupos se guardan junto a la ranura, fuera del estado de simulación.
- **Mejoras (#226)**: al seleccionar un edificio que investiga, la cuadrícula muestra cada mejora aún no investigada
  con su icono, coste, duración y efecto; las bloqueadas indican la edad o mejora previa que falta. Las mejoras en
  curso aparecen en la cola y se cancelan con reembolso. De cada línea de tropas solo sale el paso siguiente, con el
  retrato de la tropa nueva (`evolucion.md`).
- **Plan del turno siguiente** (#205): al seleccionar una unidad con orden se dibuja un rastro dorado hasta la casilla
  a la que llegará el turno siguiente (con la casilla final marcada) y, atenuado, el resto de su ruta. Desaparece al deseleccionar.
  La unidad anda su parte de este turno en cuanto recibe la orden (ver `turnos.md`); el rastro es lo que le queda.
- **Órdenes encoladas** (`Mayús` al ordenar, reglas en `unidades.md`): lo seleccionado enseña una línea a rayas de cada destino al siguiente,
  con su número (dorado; rojo si es atacar). Con `Mayús` pulsado, otra línea blanca va del último destino al ratón. Con «Mover»,
  el modo sigue hasta soltar `Mayús`. En Firefox, `Mayús`+clic derecho abre además el menú del navegador:
  ahí conviene «Mover» y clics izquierdos.
- Descripción emergente: al pasar el ratón sale un cuadro con el nombre (dorado), la descripción, el coste con icono (en rojo lo
  que falta) y, si el botón está desactivado, el motivo (faltan recursos, cola llena, población al máximo, resolviendo turno). Nombres,
  iconos y descripciones salen de `data/`: `description` en `units.json` y `buildings.json`, y `data/orders.json` para las órdenes
  genéricas (mover, entrenar, punto de reunión, cancelar).
- Cursor (parte 4): flecha dorada de pixel art (`ui/cursor`, punto activo en la punta) y reloj de arena durante la resolución del turno
  (`ui/cursor_wait`), dibujados con `art/codigo/interfaz/cursor.gd` y puestos con `Input.set_custom_mouse_cursor` al arrancar.

## Hoy

- HUD siempre visible (sin turno) con las reservas de comida, madera, oro y piedra y la población actual / máxima.
- Sobre los recursos se ven la civilización y la edad en número romano; al pasar el ratón, el nombre de la edad y la cultura («Ingleses · Cazadores de
  Britania / Edad de Piedra»). La cultura se deriva de `data/civilizations.json` y del progreso guardado.
- Cada recurso dice cuántos grupos de aldeanos trabajan en él. Los botones − y + se quitaron (Noe, 30 dic 2026).
- Icono "Terminar turno". Mientras se resuelve, la interfaz queda bloqueada (cursor de espera) y las unidades se
  mueven a la vez y sin saltos, **por pasos**: cada paso (una casilla) dura lo mismo para todas y en cada paso están en la casilla
  de la simulación; el golpe sale en su paso (#243, ver `turnos.md`). Animación siempre a ritmo normal
  (`turn_animation` en `data/visual_states.json`).
- Órdenes de la selección: ver «Panel de órdenes en cuadrícula» arriba.
- `Esc` cancela la colocación o la selección.
- Las obras muestran barra de progreso; los botones desactivados dicen el motivo (sin recursos, cola llena,
  población al máximo).
- El modo de muralla permite colocar una línea con un arrastre; su previsualización indica por tramo los obstáculos y
  los recursos disponibles.
- Lo que está en niebla no aparece en el HUD (ver `mapa.md`).
- Los efectos de trabajo (astillas, polvo, chispas) solo se dibujan en casillas con visión actual, nunca sobre la niebla.

## Decisiones de atajos (#228)

- Las teclas se derivan de los nombres localizados en `data/` y se desambiguan en orden con la primera letra libre;
  no se fijan en el código ni se reservan combinaciones del navegador.
- Los grupos de control son estado de interfaz local: se serializan en el envoltorio de guardado y no forman parte del
  estado de simulación ni de las sumas de control de multijugador.
- La selección por doble clic se limita a unidades propias visibles y dentro de la pantalla; las unidades que están
  fuera de vista no se añaden accidentalmente.

## Pantalla final y rendirse (#223)

- Al acabar la resolución de un turno con ganador (tras las animaciones) aparece `EndScreen`: título «¡Victoria!»,
  «Derrota» o «Empate» y el tablero de la partida.
- **Tablero final** (`EndBoard`; Noe, 31 dic 2026: «un tablero de puntuaciones final con el desglose de las estadísticas por turnos»), con tres pestañas:
  - **Puntuación**: una fila por jugador, del que más puntos tiene al que menos (los puntos no deciden quién gana): edad, economía, ejército,
    imperio y total (`Score`), lo recogido de cada recurso y unidades producidas, matadas y perdidas. En dorado, el que más tiene de cada
    cosa; los eliminados, apagados.
  - **Gráficas** (`TurnChart`): una línea por jugador, de su color, con la cosa que se elija arriba (puntos y sus tres partes, aldeanos,
    tropas, recursos recogidos y unidades). Al pasar el ratón, a la derecha sale el valor de cada uno en ese turno, de más a menos; señalar un nombre destaca su línea.
  - **Turno a turno**: una tabla por jugador con una fila por turno. Edad, puntos, aldeanos y tropas son los que había al acabarlo; recursos y
    unidades creadas, matadas y perdidas, solo lo de ese turno. En dorado, el turno en que avanza de edad.
  - Los datos se apuntan al cerrar cada turno (`MatchHistory`, `GameState.history`) y se guardan con la partida. Un guardado anterior empieza
    a contar donde se cargó. Tests: `tests/test_match_history.gd`.
- Al salir, **se destapa todo el mapa** (Noe, 31 dic 2026), también en el minimapa: terreno, recursos, edificios y tropas de todos, y se
  ve detrás del resumen. Solo cambia lo que se dibuja (`GameSession.reveal_map` y `screen_vision`); la niebla guardada no se toca. Quien
  cae mientras los demás siguen jugando no lo ve hasta que acaba la partida. Tests en `tests/test_victory.gd`.
- Botones: «Ver el mapa» cierra la pantalla y deja ver el mapa congelado (sin órdenes ni terminar turno) y «Nueva
  partida» vuelve al menú principal con el panel «Nueva partida» abierto y «Menú» al menú principal.
- «Rendirse» es un botón arriba a la derecha, con confirmación (`Esc` cierra la confirmación si está abierta);
  lleva a la pantalla de Derrota. `Esc` en partida abre la pausa (#225).

## Panel «Mejoras» (Noe, 27 dic 2026)

Botón «Mejoras», arriba a la derecha junto a «Rendirse», o `F2`. Abre `TechPanel` con **todas** las mejoras de `data/techs.json`,
separadas por tipo en pestañas (Noe, 28 dic 2026): «Recolección», «Ataque y vida» y «Evolución de tropas», cada una con su icono, su color y,
entre paréntesis, cuántas puedes pedir ya. El tipo sale de lo que hace la mejora (`GameData.tech_group`); la que no encaje en ninguno
iría a «Otras», que solo aparece si tiene algo. Dentro, una fila por línea de mejoras (p. ej. caballero, coracero, dragón, tanque) y una columna por cada edad
que desbloquea alguna de ese tipo. Al volver a abrirlo sale la última pestaña que miraste. Cada una enseña su edificio (con el
modelo de tu civilización y todos los que valen: el campamento minero japonés hace de herrería), lo que hace, lo que cuesta,
lo que tarda y cómo la llevas: apagada si aún no has llegado a su edad, «Antes: …» (falta la mejora previa), «Te falta el edificio», «Disponible»,
«En cola», «Investigando: N turnos» o «Investigada». **Se piden desde ahí** (Noe, 27 dic 2026): las disponibles llevan el botón
«Investigar» («Evolucionar» en las de tropas), que las paga y las encarga como si lo hicieras en el edificio. Si tienes varios
que valen, va al que menos turnos tiene en cola. Si ahora no se puede, el botón sale apagado con el motivo («Faltan recursos»,
«Cola llena»...). Las que están en cola se cancelan ahí mismo y devuelven su coste. Arriba se ven tus reservas, y el panel sigue
abierto para pedir varias. También se siguen pudiendo encargar en su edificio. `Esc` o «Cerrar» lo quitan. Tests: `tests/test_tech_panel.gd`.

## Menú principal, pausa y guardado (#225)

Todos los menús son `MenuLayer` (`src/ui/menu_layer.gd`): fondo oscuro, panel con `assets/ui/theme.tres` y una columna.
Con un menú abierto las teclas no llegan al juego y `Esc` cierra el de más arriba.

- **Arranque**: `main.gd` abre el **menú principal** (`MainMenu`) sobre un mapa de fondo (semilla fija `BG_SEED`, sin
  unidades ni niebla, cámara quieta; sin arte nuevo). Entradas: Nueva partida, Continuar, Cargar, Opciones y Salir
  (Salir no se muestra en la web). Continuar y Cargar se desactivan si no hay guardados legibles.
  `--dificultad=` y el metadato `dificultad` se saltan el menú y empiezan ya (lo usa `tools/jugar`; con `JUGAR_MENU=1`
  arranca en el menú).
- **Nueva partida** (`NewGamePanel`, Noe, 27 dic 2026: «una lista de jugadores al estilo age of empires»): a la izquierda, la
  **lista de 1 a 8 jugadores**. Tú eres la primera fila; «+ Añadir jugador» mete otra IA y «×» la quita. Cada fila tiene
  su **color** (ocho; al coger el de otro, se lo cambias), su dificultad (IA fácil / normal / difícil / diablo), su civilización,
  que puede ser «Al azar» (sale de la semilla y evita repetir), y su **equipo**, del 1 al 8 (ver «Equipos» en `turnos.md`). Con todos en el
  mismo equipo no se puede empezar. Debajo, la idea y la cultura de tu civilización. En
  medio, el tipo de mapa, su tamaño y la semilla (vacía = aleatoria; un número es esa semilla; otro texto, su hash, así que la misma
  palabra da el mismo mapa). A la derecha, las opciones de la partida: recursos, ritmo, era inicial y era final (`opciones.md`). Recuerda la última lista mientras el juego está abierto.
- **Ver una partida solo entre IA** (Noe, 27 dic 2026): en la primera fila de «Nueva partida» se elige «Tú» o una IA. Con una IA
  no juega nadie y el botón pasa a ser «Ver partida» (hacen falta al menos dos IA, de equipos distintos). Se ve todo el mapa, sin
  niebla, y los turnos pasan solos. No hay nada que mandar: en vez de recursos, órdenes y «Terminar turno» salen
  - los **mandos** (`WatchBar`): Pausar o Seguir (también `Intro`; para la animación donde esté), Turno siguiente (ve uno y para),
    Repetir y Combates en pausa, la velocidad (Normal, Rápida, Sin animación) y si la cámara va sola a lo importante. Lo elegido ahí
    vale para esa partida y no cambia las opciones de cuando se juega;
  - la **tabla** (`WatchTable`), arriba a la derecha: edad, aldeanos, tropas y reservas de cada IA; pulsar un nombre lleva a su base.

  Al hacer clic en un edificio se ve qué está produciendo. La cámara enseña como mucho las 4 cosas más importantes de cada turno, que
  aquí son de todos. Un menú abierto para la partida. Se guarda y se carga como las demás, y la pantalla final dice quién gana.
  Tests: `tests/test_watch_ai.gd`.
- **Quién juega**: bajo «Rendirse» sale la lista con el color de cada uno y la **edad** en la que está, también contra uno solo (el icono de edad y su número romano; el nombre, al pasar el ratón); los eliminados, apagados, y el equipo si hay aliados. La edad de
  todos es pública, aunque su base siga en la niebla, y cambia al acabar la animación del turno. Al llegar otro a una edad sale un aviso arriba a la izquierda. Lo de un aliado se
  selecciona en amarillo y pone «(aliado)». Cada
  jugador se llama como su pueblo («Franceses», «Franceses 2»), y así se nombra lo suyo («Arquero de los franceses»).
- **Pausa** (`PauseMenu`, `Esc` en partida): Seguir jugando, Guardar, Cargar, Opciones y Salir al menú. Si algo usa `Esc`
  antes (colocar un edificio, mover, la confirmación de rendirse), cancela eso y no abre la pausa. No
  se abre mientras se resuelve el turno. Con la partida acabada, Guardar está desactivado.
  Un botón del HUD bajo el ratón con ayuda emergente abierta se come el primer `Esc` (Godot cierra la ayuda): se vuelve a pulsar.
- **Ranuras** (`SaveSlotsPanel`, modos Guardar y Cargar): 5 manuales y 1 automática. Cada fila muestra nombre, fecha y
  turno. Al guardar se puede editar el nombre (por defecto «Partida · Turno N»). Sobrescribir y borrar piden confirmación
  (`ConfirmDialog`). Un guardado ilegible o de otra versión sale como «incompatible», no se puede cargar y se puede borrar.
- **Cargar desde la pausa** recrea la escena con la ranura elegida; desde el menú principal carga en la misma escena.
- **Salir al menú** con cambios sin guardar (el estado ya no coincide con el último guardado, manual o automático)
  pregunta: Guardar y salir (en la primera ranura libre, o la más antigua), Salir sin guardar, Cancelar.
- **Opciones** (`OptionsPanel`): volumen general, velocidad de la animación (Normal, Rápida, Sin
  animación) y si la cámara enseña lo importante del turno. Se guardan aparte de las partidas, en `user://opciones.cfg`, y se aplican al arrancar.
- La pantalla final suma el botón «Menú».
- Lógica sin interfaz en `SaveManager` (`src/save_manager.gd`); ver `turnos.md`, «Guardar y cargar». Tests:
  `tests/test_save_manager.gd` y `tests/test_menus.gd`.

## Multijugador (#230, hecho)

Detalle en `multijugador.md`. Lo que cambia en la interfaz:

- Menú principal: "Jugar con amigos" → **Crear partida…** (la misma lista de jugadores que «Nueva partida», con sitios para personas;
  después, la sala de espera con el código, el enlace y quién ha entrado) o **Unirse** (nombre, civilización, color y código; el enlace `?sala=` lo rellena). Lista de partidas en
  red guardadas en el navegador para volver de un clic.
- **Jugador local** (`GameSession.me`, hecho en la parte 4): niebla, minimapa, recursos, población, inactivos, colores de
  selección, órdenes, cámara inicial y pantalla final se calculan desde el jugador local en vez de siempre `player`.
  Contra la IA, `me` = `player` y nada cambia. `--como=rival` juega como el segundo jugador (sin IA) para probarlo.
- En red, arriba: "Juega <nombre>" o "Esperando a <nombre>" (si falta alguien de tu equipo), con lo que puedes hacer mientras y el botón de
  terminar apagado; "no está conectado"; "Sin conexión, reintentando…"; aviso de desincronización con "Volver a cargar" y "Salir al menú".
- Pausa en red: Guardar y Cargar desactivados (con el motivo); "Enlace para volver" con "Copiar"; "Salir al menú" sin
  preguntar. Pantalla final con "Tú" y el nombre del amigo.
