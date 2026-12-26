# Interfaz: HUD, paneles y respuesta visual

Todo lo que el jugador ve y toca fuera del mapa: recursos, turno, paneles de selección y de edificio, botones de
órdenes y la animación del turno.

## Principios del rediseño (#182, parte 1)

- Simple y elegante: pocos elementos, iconos antes que texto, márgenes constantes, una paleta (un solo tono
  carbón oscuro liso con filete dorado apagado, como el RTS de referencia; el dorado marca lo importante: "Terminar turno") y una tipografía. Paneles y botones son planos (sin texturas); el tema vive en `assets/ui/theme.tres`.
- Sin barra superior ni indicador de turno (cambio pedido en #182): los recursos viven en una columna abajo a la
  izquierda de la barra inferior (ver más abajo). "Terminar turno" es un icono dorado (triángulo con barra, tooltip "Terminar turno") a la izquierda del minimapa, abajo a la derecha.
  No hay selector de velocidad: la animación va siempre a ritmo normal.
- Minimapa (parte 2): esquina inferior derecha (260×130), con el icono de "Terminar turno" a su izquierda, siempre visible. Dibuja el mapa como un rombo
  (igual que la vista isométrica) con terreno, niebla (sin explorar = vacío, recordado = oscurecido), recursos
  conocidos, edificios y unidades propias (unidades solo en casillas visibles) con el color del jugador, y un
  rectángulo con la vista de la cámara. Clic o arrastre con el botón izquierdo centran la cámara en ese punto
  (limitado al mapa); los clics en el minimapa no llegan al mapa. Se repinta al cambiar el estado (turno) y el
  rectángulo, al mover la cámara. Conversión en `MinimapMath`, con tests.
- Panel de selección (parte 3): ya no flota en el centro: es la cabecera del panel de la derecha de los recursos (ver "Órdenes"). Con algo seleccionado
  muestra retrato de 48×48, nombre (dorado), una línea de estado y, según el caso, una barra de avance (obra del
  edificio o encargo en cabeza de la cola) o, con varias unidades, un icono con "×N" por tipo (el nombre sale al pasar
  el ratón). Sin selección el panel se oculta (queda el mapa libre). Un edificio manda sobre las unidades. Nombre,
  plural y retrato salen de `data/units.json` y `data/buildings.json` (`name`, `plural`, `portrait`); el resumen se
  calcula en `SelectionSummary`, con tests. Las unidades no tienen vida (no hay combate), así que se muestra su estado
  y carga; "vida" llegará con el combate. El panel de edificio ya no repite retrato y nombre.
- Barra inferior (parte 3): ya no ocupa todo el ancho. Son paneles de 210 de alto, mismo carbón y filete dorado arriba:
  a la izquierda el de recursos (190 de ancho), a su derecha se abre el de **órdenes** (solo con unidades
  seleccionadas), en el centro el de selección y abajo a la derecha "Terminar turno" y el minimapa. Entre medias se ve
  el mapa. Los clics en los paneles no llegan al mapa. El panel de edificio ocupa el sitio de las órdenes.
- Órdenes (parte 3): un solo panel (280×210) a la derecha de los recursos con la selección arriba y debajo las acciones, **todas como iconos** de 44×44 en cuadrícula (el nombre y el coste salen al pasar el ratón): "Mover" (icono `ui/move`), con un explorador "Exploración automática" (icono `ui/explore`, una brújula; en un grupo mixto solo afecta a los exploradores) y, con aldeanos, un icono por edificio; con un edificio, entrenar, punto de reunión, un icono por encargo en cola (clic = cancelar) y cancelar obra. El estado ("Inactivo", obra) lo da la cabecera de selección. Así el panel mide siempre lo mismo. Seleccionar unidades
  **no** dibuja la ruta: hay que pulsar "Mover"; entonces el cursor muestra la ruta prevista y el siguiente clic
  izquierdo en el mapa da la orden (un recurso, obra o granja hace su acción: recolectar, ayudar a construir, cultivar).
  Clic derecho o `Esc` cancelan el modo. El clic derecho directo sobre el mapa sigue dando la orden.
- Columna de recursos (parte 3): abajo a la izquierda, una fila por recurso (comida, madera, oro, piedra) con icono,
  reserva, aldeanos que lo recogen (órdenes activas; la granja cuenta como comida; `Hud.gatherer_counts`, con test)
  y variación neta estimada de la reserva en la siguiente resolución (simulación de una copia del estado, sin alterar
  la partida; `GameSession.forecast_stock_delta`, con test). En multijugador es una estimación según las órdenes
  conocidas. Debajo, la población "actual/máxima" (se pone roja al llegar al
  máximo). Debajo, una fila con el icono de aldeano y cuántos están **inactivos** (sin orden activa;
  `Hud.idle_villager_count`, con test), en ámbar si hay alguno (y los contadores por recurso: **solo aldeanos del jugador**, nunca los del rival, #222). La cámara empieza centrada en la base del jugador. El icono es un botón: cada clic selecciona el siguiente aldeano inactivo (por id, cíclico; `Hud.next_idle_villager`, con test) y centra la cámara en él. El nombre sale al pasar el ratón. Las órdenes y el panel de edificio empiezan a su derecha.
- Panel de órdenes en cuadrícula (parte 4): una sola cuadrícula de botones de 44×44 con icono (`OrderGrid` / `OrderButton`), pintada
  a partir de `OrderList.for_selection`, que lee el estado y `data/` (sin nodos, con tests). Aldeanos: Mover y un botón por edificio
  construible; explorador: Mover y Exploración automática; centro urbano: entrenar, punto de reunión (informativo: se fija con clic derecho en el mapa)
  y un botón por encargo en cola (clic = cancelar y recuperar el coste); obra: cancelar. Ya no existe `BuildingPanel`: todo vive
  en esta cuadrícula, y los botones se actualizan sin recrearse mientras la lista no cambie (el cuadro emergente no parpadea).
- Murallas (#227): al elegir el botón de muralla, arrastrar el ratón traza la línea y muestra cada tramo en verde si se
  puede construir o en rojo si no; al soltar se levantan los tramos posibles. Las barreras y torres enseñan su coste y
  requisito de edad en el cuadro emergente. Clic derecho o `Esc` cancela el modo.
- **Exploración activada/desactivada** (#205): el botón `ui/explore` tiene dos aspectos: **activado** (fondo resaltado y
  marco dorado) cuando la selección tiene la orden `explore`, y **desactivado** (normal) si no; se actualiza al cambiar
  la orden. `OrderList` calcula el estado leyendo la simulación (con test); el icono es el mismo.
- **Atajos de órdenes (#228)**: cada botón disponible recibe una tecla única a partir del nombre localizado de la orden,
  unidad o edificio en `data/`; si la inicial está ocupada se usa la siguiente letra libre del nombre. La tecla se ve en
  el tooltip y activa el mismo botón que el ratón. `F1` lista las teclas globales y las órdenes disponibles.
- **Grupos de control (#228)**: `Mayús+1..9` asigna la selección a un grupo; `1..9` la recupera y una segunda pulsación
  centra la cámara. Solo se guardan unidades propias vivas. Doble clic selecciona todas las unidades propias visibles
  del mismo tipo en pantalla; `Mayús`+clic añade o quita unidades.
- **Atajos globales (#228)**: `Intro` termina turno, `Punto` salta al siguiente aldeano inactivo, `Inicio` centra el
  centro urbano y `Supr` cancela la orden de las unidades, la cola del edificio o su obra. No se usan combinaciones
  `Ctrl+número`, reservadas por el navegador. Los grupos se guardan junto a la ranura, fuera del estado de simulación.
- **Mejoras (#226)**: al seleccionar un edificio que investiga, la cuadrícula muestra cada mejora aún no investigada
  con su icono, coste, duración y efecto; las bloqueadas indican la edad o mejora previa que falta. Las mejoras en
  curso aparecen en la cola y se cancelan con reembolso.
- **Plan del turno siguiente** (#205): al seleccionar una unidad con orden se dibuja un rastro dorado hasta la casilla
  a la que llegará el turno siguiente (con la casilla final marcada) y, atenuado, el resto de su ruta. Si va a
  construir una obra aún no vista, se ve la obra en su fase más temprana, semitransparente. Desaparece al deseleccionar.
  La unidad no se mueve hasta terminar el turno.
- **Posturas y avanzar atacando (#243, diseño)**: botones de postura de las unidades militares en el panel de selección y botón/tecla **A**
  «Avanzar atacando» en las órdenes (detalle en `combate.md`).
- Descripción emergente: al pasar el ratón sale un cuadro con el nombre (dorado), la descripción, el coste con icono (en rojo lo
  que falta) y, si el botón está desactivado, el motivo (faltan recursos, cola llena, población al máximo, resolviendo turno). Nombres,
  iconos y descripciones salen de `data/`: `description` en `units.json` y `buildings.json`, y `data/orders.json` para las órdenes
  genéricas (mover, entrenar, punto de reunión, cancelar).
- Cursor (parte 4): flecha dorada de pixel art (`ui/cursor`, punto activo en la punta) y reloj de arena durante la resolución del turno
  (`ui/cursor_wait`), dibujados con `art/codigo/interfaz/cursor.gd` y puestos con `Input.set_custom_mouse_cursor` al arrancar.

## Hoy

- HUD siempre visible (sin turno) con las reservas de comida, madera, oro y piedra y la población actual / máxima.
- La columna inferior izquierda identifica civilización, cultura de la edad actual y edad («Inglaterra · Cazadores de
  Britania / Edad de Piedra»); la cultura se deriva de `data/civilizations.json` y del progreso guardado.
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
  «Derrota» o «Empate» y una tabla con una columna por jugador (Tú / Rival): turnos jugados, comida, madera, oro y piedra
  recogidos, unidades producidas, perdidas y matadas (`EndScreen.summary_rows`, con test).
- Botones: «Seguir mirando» cierra la pantalla y deja ver el mapa congelado (sin órdenes ni terminar turno) y «Nueva
  partida» vuelve al menú principal con el panel «Nueva partida» abierto y «Menú» al menú principal.
- «Rendirse» es un botón arriba a la derecha, con confirmación (`Esc` cierra la confirmación si está abierta);
  lleva a la pantalla de Derrota. `Esc` en partida abre la pausa (#225).

## Menú principal, pausa y guardado (#225)

Todos los menús son `MenuLayer` (`src/ui/menu_layer.gd`): fondo oscuro, panel con `assets/ui/theme.tres` y una columna.
Con un menú abierto las teclas no llegan al juego y `Esc` cierra el de más arriba.

- **Arranque**: `main.gd` abre el **menú principal** (`MainMenu`) sobre un mapa de fondo (semilla fija `BG_SEED`, sin
  unidades ni niebla, cámara quieta; sin arte nuevo). Entradas: Nueva partida, Continuar, Cargar, Opciones y Salir
  (Salir no se muestra en la web). Continuar y Cargar se desactivan si no hay guardados legibles.
  `--dificultad=` y el metadato `dificultad` se saltan el menú y empiezan ya (lo usa `tools/jugar`; con `JUGAR_MENU=1`
  arranca en el menú).
- **Nueva partida** (`NewGamePanel`): semilla (vacía = aleatoria; un número es esa semilla; otro texto, su hash, así que la
  misma palabra da el mismo mapa), dificultad del rival (Fácil / Normal / Difícil, con su descripción), tipo y tamaño
  del mapa y civilización del jugador. La civilización muestra su idea y cultura de la Edad de Piedra; Inglaterra es la
  predeterminada. El rival elige otra civilización válida de forma determinista con la semilla. Sustituye al antiguo
  selector de dificultad.
- **Pausa** (`PauseMenu`, `Esc` en partida): Seguir jugando, Guardar, Cargar, Opciones y Salir al menú. Si algo usa `Esc`
  antes (colocar un edificio, mover, avanzar atacando, la confirmación de rendirse), cancela eso y no abre la pausa. No
  se abre mientras se resuelve el turno. Con la partida acabada, Guardar está desactivado.
  Un botón del HUD bajo el ratón con ayuda emergente abierta se come el primer `Esc` (Godot cierra la ayuda): se vuelve a pulsar.
- **Ranuras** (`SaveSlotsPanel`, modos Guardar y Cargar): 5 manuales y 1 automática. Cada fila muestra nombre, fecha y
  turno. Al guardar se puede editar el nombre (por defecto «Partida · Turno N»). Sobrescribir y borrar piden confirmación
  (`ConfirmDialog`). Un guardado ilegible o de otra versión sale como «incompatible», no se puede cargar y se puede borrar.
- **Cargar desde la pausa** recrea la escena con la ranura elegida; desde el menú principal carga en la misma escena.
- **Salir al menú** con cambios sin guardar (el estado ya no coincide con el último guardado, manual o automático)
  pregunta: Guardar y salir (en la primera ranura libre, o la más antigua), Salir sin guardar, Cancelar.
- **Opciones** (`OptionsPanel`): volumen general y velocidad de la animación (Normal, Rápida, Sin
  animación). Se guardan aparte de las partidas, en `user://opciones.cfg`, y se aplican al arrancar.
- La pantalla final suma el botón «Menú».
- Lógica sin interfaz en `SaveManager` (`src/save_manager.gd`); ver `turnos.md`, «Guardar y cargar». Tests:
  `tests/test_save_manager.gd` y `tests/test_menus.gd`.

## Expositor del juego (#278, diseño pendiente de implementar)

El expositor es una enciclopedia de consulta desde el menú principal: explica lo que se puede encontrar o hacer en
la versión instalada, sin iniciar una partida ni modificar guardados. Se entrega por secciones; solo aparecen las
secciones ya implementadas en el expositor. No añade contenido ni cambia las reglas del juego.

### Navegación y presentación

- El menú principal ofrece **Expositor** también en web y sin guardados. Abre un panel con secciones y una lista de
  entradas; al elegir una se ve su ficha. **Atrás** y `Esc` vuelven al nivel anterior y, desde la raíz, al menú
  principal. Ratón y teclado permiten llegar a todos los controles; listas y fichas largas tienen desplazamiento y
  son legibles en el navegador sin quedar recortadas. El panel usa el tema y el estilo de los menús existentes.
- Las fichas contienen nombre, descripción breve y características relevantes. Los valores son **base**, sin
  civilización, mejoras ni circunstancias de una partida, y se indican como tales; no se muestran costes de
  entrenamiento para algo que no se puede entrenar, aunque existan en sus datos. Los requisitos de edad y los
  modificadores aplicables se identifican como tales, no como valores garantizados de todas las partidas.
- Las listas se construyen a partir de los datos y las posibilidades reales del juego, no de tablas copiadas del
  diseño ni de una partida guardada. Un tipo definido en datos solo entra si puede aparecer, construirse o producirse
  en una partida normal; los neutrales se identifican como tales. Los alias de guardados antiguos no son
  civilizaciones seleccionables. Los tipos reemplazados en edades posteriores siguen siendo consultables si fueron
  utilizables en alguna edad. No confundir un desbloqueo por edad con contenido todavía no implementado.
- Los datos y las reglas de la versión ejecutada mandan sobre los documentos de diseño, que pueden describir partes
  futuras o contener cifras antiguas. Si no hay un dato o una mecánica aún no funciona, se omite; no se inventa una
  cifra ni se presenta un plan como disponible. La ficha no oculta un tipo jugable porque su arte sea provisional.
  Cuando llegue contenido nuevo, debe aparecer junto a sus datos y reglas, sin mantener un segundo catálogo de cifras.
- Para edificios y unidades se muestra el **modelo del juego**, no solo el retrato: edificio terminado o unidad en
  reposo, con un color de jugador reconocible. Se eligen civilización y edad entre las combinaciones en que el tipo
  puede aparecer; al cambiar ambas, se muestra el mismo arte y el mismo recurso alternativo que usaría una partida.
  Una variante común o reutilizada se identifica como **modelo compartido/provisional**, sin sugerir que es una
  variante propia ya terminada (#273). No se crea arte para el expositor. Si no puede cargarse el modelo, se avisa
  claramente en la ficha sin ocultar el nombre ni las características.

### Contenido de las secciones

- **Civilizaciones:** las seleccionables de `data/civilizations.json`, con nombre, descripción y cultura inicial.
  Sus efectos se explican solo si funcionan y con sus condiciones reales; las unidades y edificios exclusivos
  pendientes de #273 no se anuncian como existentes.
- **Edificios:** tipos presentes o construibles, incluidos los iniciales. Nombre, descripción, modelo, huella,
  edad requerida y, cuando corresponda, coste base, esfuerzo, vida, armadura, población, producción y función de
  depósito o defensa, desde `data/buildings.json` y las reglas efectivas. Un centro urbano inicial se identifica
  como tal, sin atribuirle un coste de construcción inexistente.
- **Unidades:** tipos producibles, iniciales y neutrales presentes en partidas normales. Nombre, descripción, modelo,
  edad requerida si corresponde, movimiento por turno, visión, vida, ataque, armadura y alcance; coste y duración
  solo si se pueden producir. Se indican funciones como recolección o combate y ventajas existentes cuando procedan.
  Los atributos salen de `data/units.json` y las reglas efectivas; por ejemplo, el explorador inicial no se presenta
  como entrenable solo porque tenga un coste en datos.
- **Mapas:** tipos y descripciones de `data/map_types.json`, tamaños disponibles y sus dimensiones en casillas,
  biomas de `data/biomes.json` y terrenos con sus efectos sobre movimiento y construcción. Se explica que la semilla
  determina el mapa y que un tipo describe generación, no una distribución idéntica en cada partida. En la versión
  actual hay seis tipos, tamaños 56×56, 72×72 y 96×96 y cuatro biomas; se leen de los datos al implementarlo.
- **Cómo se juega:** resúmenes navegables de épocas y avances, economía y población, construcción y producción,
  mejoras, movimiento, exploración y niebla, combate y defensas, turnos y victoria, rival y dificultades, partida
  con un amigo, guardado, controles, opciones y sonido. Deben describir solo funciones efectivamente disponibles,
  incluidos requisitos o límites relevantes; los números configurables salen de los mismos datos usados en partida
  (`data/ages.json`, `techs.json`, `resources.json`, `game_config.json` y demás catálogos pertinentes). La consulta
  en red no presupone que el servidor esté conectado.

### Criterios de aceptación del expositor

- Dado el menú principal sin guardados, cuando se abre Expositor, se navega y se vuelve con Atrás o `Esc`, entonces
  se recupera el menú sin crear partida ni alterar archivos de guardado; funciona también en el navegador.
- Dadas las civilizaciones seleccionables, cuando se consulta su lista, entonces cada una muestra su nombre y
  descripción de datos, sin los alias ni contenido exclusivo aún pendiente.
- Dado un edificio o unidad presente en una partida normal, cuando se abre su ficha, entonces se identifica el
  tipo, se ve su modelo real y sus características base coinciden con datos y reglas; iniciales, neutrales,
  producibles y requisitos no se confunden.
- Dadas dos combinaciones de civilización y edad disponibles, cuando se cambia de una a otra, entonces el modelo
  coincide con el que usaría el juego; un modelo compartido o reutilizado se indica como provisional, y la ausencia
  de un recurso muestra un aviso sin impedir leer la ficha.
- Dados los mapas, cuando se consulta cada tipo, entonces su descripción, tamaños, biomas y restricciones del terreno
  corresponden a la versión instalada, sin prometer una distribución exacta para toda semilla.
- Dado un resumen de cualquier sistema disponible, entonces describe sus reglas reales y no anuncia funciones
  futuras como implementadas; al cambiar un valor en datos, el valor mostrado cambia sin editar otra tabla.
- Dadas las listas y fichas en web, cuando se usan ratón o teclado y se desplaza el contenido, entonces todos los
  controles y textos son accesibles y ninguna sección exige iniciar una partida.

### Decisiones

- #278: fichas concisas con valores base y requisitos explícitos; el expositor no simula bonos ni una partida de
  ejemplo. Las variantes de civilización y edad sirven para inspeccionar arte real, no para prometer variantes futuras.
- #278: una primera parte incluye navegación y civilizaciones; después, edificios, unidades, mapas y resúmenes del
  resto de sistemas. Cada parte agrega una consulta completa y comprobable por sí sola en el navegador.
- #278: se respeta la constitución: consulta de solo lectura separada de la simulación, datos existentes como fuente,
  sin recursos ajenos ni dependencias nuevas; las pruebas de cada parte comprueban navegación, disponibilidad y
  correspondencia con los datos y reglas, además de la prueba visual en navegador.

## Multijugador (#230, hecho)

Detalle en `multijugador.md`. Lo que cambia en la interfaz:

- Menú principal: "Jugar con un amigo" → **Crear partida** (nombre, semilla; muestra código, enlace con "Copiar" y
  "Esperando a que entre tu amigo…") o **Unirse** (nombre y código; el enlace `?sala=` lo rellena). Lista de partidas en
  red guardadas en el navegador para volver de un clic.
- **Jugador local** (`GameSession.me`, hecho en la parte 4): niebla, minimapa, recursos, población, inactivos, colores de
  selección, órdenes, cámara inicial y pantalla final se calculan desde el jugador local en vez de siempre `player`.
  Contra la IA, `me` = `player` y nada cambia. `--como=rival` juega como el segundo jugador (sin IA) para probarlo.
- Al terminar el turno en red: interfaz bloqueada y aviso arriba "Esperando a <nombre>…"; "<nombre> ya ha terminado su
  turno"; "<nombre> no está conectado"; "Sin conexión, reintentando…"; aviso de desincronización con "Volver a cargar"
  y "Salir al menú".
- Pausa en red: Guardar y Cargar desactivados (con el motivo); "Enlace para volver" con "Copiar"; "Salir al menú" sin
  preguntar. Pantalla final con "Tú" y el nombre del amigo.
