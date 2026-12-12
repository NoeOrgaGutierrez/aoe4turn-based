# Feature Specification: Apartado gráfico (sprites isométricos y animaciones)

**Feature Branch**: `feature/006-apartado-grafico`

**Created**: 2026-12-12

**Status**: Draft

**Input**: User description: "Issue #22 — 006 Apartado gráfico: sprites isométricos y animaciones. Sustituir todas las formas provisionales (rombos de color, círculos) por arte isométrico propio generado por código, con animaciones, movimiento fluido y respuesta visual clara a cada acción. Hoja de ruta: versión 0.3 Presentación, orden 006. Depende de 005 (granjas)."

## Clarifications

### Session 2026-12-12

**Resueltas por defecto (valores razonables, ajustables; a confirmar por Noe en `/speckit-clarify`):**

- ¿Casillas de 64×32 o 128×64? → Se mantienen **64×32** (encajan con la proyección 2:1 de la cámara de la muestra y con el mapa actual); menor peso en la web. Si el detalle resultara insuficiente, se reevalúa en `/speckit-clarify`.
- ¿Animar todas las unidades a la vez o por jugador? → **Todas a la vez**, como exige el criterio de aceptación de movimiento fluido.
- Duración por defecto de la animación del turno → **1,5 s** en velocidad normal, **0,5 s** en rápida y **0 s** al saltar; valores ajustables como datos.
- Calidad de generación del arte (motor de render más lento y fiel frente a uno rápido) → es una decisión **técnica de herramienta**, no de comportamiento del juego; se decide en `plan.md`. La spec solo exige que el resultado sea reproducible y cumpla la dirección de arte.
- El arte de edificios y recursos es el de la dirección de arte aprobada (low-poly, cálido, color de equipo en zonas concretas). Las unidades y edificios militares quedan fuera (009–010).
- El color de cada jugador se toma de los colores de equipo ya existentes en el juego; esta feature no añade jugadores ni colores nuevos.
- Los umbrales de estado visual de los recursos (lleno / medio / vacío / agotado) y de las etapas de construcción (2–3) son **datos**, no lógica fija.
- Las animaciones y efectos son **solo presentación**: no alteran la simulación ni el estado guardado.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Un mapa con terreno y recursos de verdad (Priority: P1)

El jugador abre la partida y ve un mapa con hierba variada, tierra y agua con orilla, sin bordes duros entre tipos de terreno, y sobre él árboles, arbustos de bayas, minas de oro y de piedra con arte propio. De un vistazo distingue un árbol, una mina de oro y una de piedra. Cuando un recurso se va agotando, su aspecto cambia (arbusto lleno → medio → vacío; árbol → tocón; mina llena → media → agotada). Lo que está más abajo en pantalla tapa a lo que tiene detrás.

**Why this priority**: Es la base visual del resto del arte y da la primera captura "de juego de verdad"; además fija el pipeline, la escala, la luz y el orden de profundidad que usan todas las historias siguientes.

**Independent Test**: Abrir el mapa inicial y comparar con una captura de referencia; agotar parcialmente un recurso y comprobar que cambia de etapa; generar el mapa dos veces con la misma semilla y comprobar que las variaciones de terreno son idénticas.

**Acceptance Scenarios**:

1. **Given** un mapa generado con una semilla, **When** se muestra dos veces con la misma semilla, **Then** la distribución de variaciones de hierba y de árboles es idéntica.
2. **Given** dos tipos de terreno contiguos (hierba/tierra, tierra/agua, hierba/agua), **When** se muestran, **Then** la frontera usa una transición suave y no un borde duro de rombos.
3. **Given** un recurso con cantidad restante, **When** esa cantidad cruza un umbral definido en los datos, **Then** el sprite pasa a la etapa visual correspondiente (llena → media → vacía/agotada; árbol → tocón al agotarse).
4. **Given** una unidad que pasa por detrás de un árbol o de un edificio de varias casillas, **When** se dibuja la escena, **Then** el objeto situado más abajo en pantalla tapa al que está detrás, incluso en edificios de varias casillas.
5. **Given** el zoom normal, **When** el jugador mira un aldeano, un árbol, una mina de oro y una de piedra, **Then** los distingue entre sí sin leer texto.

---

### User Story 2 - Edificios con huella exacta y progreso de obra visible (Priority: P1)

Cada edificio (centro urbano, casa, aserradero, molino, campamento de minería y granja) se ve con su modelo propio, ocupando exactamente su huella en casillas y anclado a su casilla. Mientras se construye muestra 2–3 etapas visuales según el progreso (andamios, estructura…) y al terminar se ve completo con su color de equipo y una animación discreta (humo, bandera, aspas). Al colocar un edificio, el jugador ve una previsualización semitransparente en verde si es válido o en rojo si no lo es. Cuando un edificio produce, aparece un indicador encima con icono y progreso. La granja muestra sus estados: sembrada → creciendo → lista → agotada.

**Why this priority**: Los edificios son lo más grande y reconocible del mapa y condicionan el orden de profundidad y la lectura de quién es cada cosa.

**Independent Test**: Colocar cada edificio, comprobar la previsualización, avanzar la obra y verificar las etapas y el aspecto final; poner un edificio a producir y ver su indicador.

**Acceptance Scenarios**:

1. **Given** un edificio colocado, **When** se dibuja, **Then** cubre exactamente su huella (centro urbano 3×3; casa y campamentos 2×2; granja según su dato) y no invade casillas vecinas.
2. **Given** una obra en curso, **When** su progreso cruza el umbral de una etapa, **Then** el aspecto cambia a la etapa siguiente; **When** se completa, **Then** se muestra el modelo terminado.
3. **Given** el jugador eligiendo dónde colocar un edificio, **When** mueve el cursor sobre una zona válida, **Then** ve la previsualización semitransparente en verde; **When** la zona no es válida, **Then** la ve en rojo.
4. **Given** un edificio que está produciendo (aldeanos), **When** se dibuja, **Then** muestra encima un icono de lo que produce y su barra de progreso, sin tapar el juego.
5. **Given** edificios de dos jugadores, **When** se miran a zoom normal, **Then** el color de equipo identifica a quién pertenece cada uno.
6. **Given** una granja, **When** pasa por sus estados de cultivo, **Then** su aspecto refleja sembrada, creciendo, lista o agotada.

---

### User Story 3 - Aldeanos animados con movimiento fluido (Priority: P1)

El aldeano tiene color de equipo, mira en la dirección en la que se mueve o hacia su objetivo (8 direcciones) y se anima según lo que hace: reposo, caminar, talar, recoger bayas, picar, construir, cultivar y caminar con carga (la carga —madera, comida, oro o piedra— es visible al volver a depositar). Al resolver el turno, todas las unidades recorren su ruta casilla a casilla a la vez, en lugar de teletransportarse. El jugador puede elegir la velocidad de la animación del turno (normal, rápida) o saltarla. El aldeano recién producido aparece con un efecto breve.

**Why this priority**: Es la historia más grande y la que más transforma la sensación de juego; convierte la resolución del turno en algo legible.

**Independent Test**: Ordenar varios movimientos y acciones, resolver el turno y observar el recorrido simultáneo y las animaciones; repetir saltando la animación y comprobar que el estado final es idéntico.

**Acceptance Scenarios**:

1. **Given** un aldeano que se mueve en cada una de las 8 direcciones, **When** se dibuja, **Then** mira en la dirección de su movimiento.
2. **Given** un aldeano que realiza una acción (talar, bayas, picar, construir, cultivar), **When** se dibuja, **Then** muestra la animación de esa acción mirando hacia su objetivo.
3. **Given** un aldeano que lleva recursos, **When** camina hacia el depósito, **Then** se ve la carga correspondiente al tipo de recurso; **When** deposita, **Then** la carga deja de verse.
4. **Given** varias unidades con rutas de distinta longitud, **When** se resuelve el turno, **Then** todas empiezan a la vez y recorren su ruta casilla a casilla de forma fluida, sin saltos.
5. **Given** una animación de turno en curso, **When** el jugador elige "rápida" o "saltar", **Then** la animación acelera o termina de inmediato y el estado de la partida es exactamente el mismo que sin saltarla.
6. **Given** un aldeano recién producido, **When** aparece, **Then** se muestra con un efecto breve (polvo) en su casilla.

---

### User Story 4 - Respuesta visual clara a cada acción (Priority: P2)

El jugador ve qué está seleccionado (elipse con el color del jugador bajo cada unidad o edificio seleccionado), qué hay bajo el ratón (resaltado y casilla bajo el cursor) y qué pasará al dar una orden (previsualización de la ruta y de dónde terminará la unidad este turno). Al dar una orden aparece un marcador animado (mover, recolectar, construir, punto de reunión con bandera). Al depositar recursos salen textos flotantes ("+10 madera") con el icono del recurso. Las barras de progreso (construcción, producción) son visibles sin tapar el juego.

**Why this priority**: Hace el juego comprensible y agradable de manejar, pero depende de que ya existan el mapa, los edificios y las unidades con arte.

**Independent Test**: Seleccionar una unidad y un edificio, dar órdenes de cada tipo y depositar recursos, comprobando cada elemento de respuesta visual.

**Acceptance Scenarios**:

1. **Given** unidades o edificios seleccionados, **When** se dibuja, **Then** cada uno muestra una elipse con el color de su jugador bajo él.
2. **Given** el cursor sobre un objeto o una casilla, **When** se mueve, **Then** el objeto se resalta y la casilla bajo el cursor se marca.
3. **Given** una unidad seleccionada y el cursor sobre un destino, **When** el jugador va a dar una orden de movimiento, **Then** ve la ruta prevista y la casilla donde terminará este turno.
4. **Given** una orden de mover, recolectar, construir o fijar punto de reunión, **When** se da, **Then** aparece el marcador animado correspondiente (bandera para el punto de reunión) y desaparece solo.
5. **Given** un aldeano que deposita recursos, **When** se resuelve el depósito, **Then** sube un texto flotante con la cantidad, el nombre y el icono del recurso.
6. **Given** una obra o una producción en curso, **When** se dibuja, **Then** su barra de progreso es legible y no cubre unidades ni otros objetos relevantes.

---

### User Story 5 - Interfaz con iconos y estilo coherente (Priority: P2)

La barra superior muestra iconos de los cuatro recursos y la población (actual/máximo), con un aviso visual al llegar al límite. El panel de selección muestra retrato, nombre, estado (vida o carga) y botones con icono y coste. Los paneles aparecen con una animación discreta, los botones reaccionan al pulsarse y los recursos que cambian se destacan brevemente. Todo comparte el estilo del juego (paneles de madera o piedra low-poly).

**Why this priority**: Completa la apariencia de producto pulido; no bloquea las historias de mapa y unidades.

**Independent Test**: Jugar unos turnos mirando solo la interfaz: recursos, población al límite, selección de aldeano y de cada edificio, pulsación de botones.

**Acceptance Scenarios**:

1. **Given** la barra superior, **When** cambian los recursos o la población, **Then** el valor se actualiza con un destacado breve y, si la población llega al máximo, aparece un aviso visual.
2. **Given** un aldeano o un edificio seleccionado, **When** se muestra el panel, **Then** incluye su retrato, nombre, estado y botones con icono y coste (aldeano, casa, campamentos, granja, punto de reunión, cancelar).
3. **Given** un panel que aparece o un botón pulsado, **When** ocurre, **Then** hay una animación breve y discreta que no retrasa la acción.
4. **Given** toda la interfaz, **When** se compara con el mapa, **Then** comparte estilo, paleta y luz con el arte del mundo.

---

### User Story 6 - Efectos, generación reproducible del arte y rendimiento (Priority: P3)

El juego muestra efectos de polvo (al aparecer o construir), astillas (al talar) y chispas (al picar). Todo el arte se regenera con un solo comando (todo o un solo modelo) a partir del código del repositorio, produciendo siempre las mismas imágenes; los resultados se versionan para que el juego y el CI no necesiten el programa de modelado. Una guía documenta cómo añadir un modelo nuevo, y existe una forma manual de regenerar el arte en el repositorio y recibir el resultado como propuesta de cambio. El juego mantiene fluidez y tamaño razonable en escritorio y en el navegador.

**Why this priority**: Pulido y mantenibilidad; las demás historias ya son jugables sin esto, pero es necesario para cerrar la feature y para que las features militares (009–010) reutilicen el pipeline.

**Independent Test**: Ejecutar el comando de regeneración dos veces y comparar las imágenes; ejecutar el flujo manual y comprobar que propone el arte; medir fps y tamaño del build web.

**Acceptance Scenarios**:

1. **Given** el repositorio recién clonado sin el programa de modelado, **When** se abre el juego, **Then** funciona con todo el arte ya incluido.
2. **Given** el comando de regeneración, **When** se ejecuta dos veces sin cambios en el código, **Then** produce imágenes idénticas; **When** se indica un solo modelo, **Then** solo se regenera ese.
3. **Given** el flujo manual de regeneración, **When** se lanza, **Then** regenera el arte y propone un cambio con el resultado.
4. **Given** una persona que quiere añadir un modelo nuevo, **When** sigue la guía de arte, **Then** consigue integrarlo sin cambiar la simulación.
5. **Given** acciones de talar, picar, aparecer o construir, **When** ocurren, **Then** se muestra el efecto correspondiente.

---

### Edge Cases

- Un recurso se agota en el mismo turno en que una unidad lo está recolectando: el cambio de aspecto ocurre al terminar la animación del turno, no antes.
- Un recurso o edificio queda justo en el umbral entre dos etapas visuales: se elige siempre una sola etapa de forma determinista.
- Varias unidades entran en la misma casilla o se cruzan durante la animación del turno: se dibujan sin parpadeos y con orden de profundidad correcto.
- El jugador pulsa "saltar" a mitad de la animación o da una orden nueva mientras anima: la animación se completa de inmediato y el estado resultante es idéntico al de la resolución sin animar.
- Se carga una partida guardada: los edificios, recursos y unidades se muestran directamente en su estado correcto, sin animaciones de transición.
- Un edificio de varias casillas parcialmente tapado o con unidades pasando por detrás: el orden de profundidad se mantiene correcto en toda la huella.
- Edificios en construcción durante la previsualización de otro: el color verde/rojo es siempre distinguible del color de equipo.
- Navegador con menos recursos que el escritorio: los efectos pueden reducirse sin cambiar el estado de la partida ni la legibilidad.

## Requirements *(mandatory)*

### Functional Requirements

**Dirección de arte y pipeline**

- **FR-001**: Todo el arte del juego (terreno, recursos, edificios, unidades, efectos e interfaz) MUST generarse por código a partir de scripts del repositorio, sin modelado manual ni recursos de terceros.
- **FR-002**: Todo el arte MUST compartir cámara, escala (los mismos píxeles por metro), luz principal y de contorno, y paleta, de modo que ningún elemento desentone; el estilo es el de la muestra aprobada (low-poly con biseles suaves, materiales sencillos, luz cálida, sombras suaves).
- **FR-003**: Debe existir un único comando que regenere todo el arte o solo un modelo concreto, y la misma entrada MUST producir las mismas imágenes.
- **FR-004**: Las imágenes generadas y sus recursos asociados MUST estar versionados en el repositorio, de modo que el juego y el CI funcionen sin el programa de modelado.
- **FR-005**: Debe existir un flujo manual que regenere el arte y proponga el resultado como cambio en el repositorio.
- **FR-006**: Debe existir una guía (`docs/ART.md`) que explique cómo añadir un modelo nuevo.
- **FR-007**: El color de equipo MUST aplicarse en el juego a zonas concretas de cada modelo (ropa, tejados, banderas) sin duplicar las imágenes por jugador.

**Mapa y recursos**

- **FR-008**: El mapa MUST dibujarse con tiles de hierba (al menos 3 variaciones), tierra y agua con orilla, con transiciones sin bordes duros entre tipos.
- **FR-009**: La distribución de variaciones de terreno y de variantes de árboles (al menos 3) MUST ser determinista para una misma semilla.
- **FR-010**: Árboles, arbustos de bayas, minas de oro y minas de piedra MUST tener sprite propio; su etapa visual MUST reflejar la cantidad restante según umbrales definidos en datos.
- **FR-011**: Un árbol agotado MUST mostrarse como tocón; una mina agotada y un arbusto vacío MUST mostrarse en su estado agotado.
- **FR-012**: El orden de dibujo MUST ser por profundidad: lo más abajo en pantalla tapa a lo que tiene detrás, también para edificios de varias casillas y unidades que pasan por detrás.

**Edificios**

- **FR-013**: Cada edificio (centro urbano, casa, aserradero, molino, campamento de minería, granja) MUST tener modelo propio, ocupar exactamente su huella y anclarse a su casilla.
- **FR-014**: Una obra MUST mostrar de 2 a 3 etapas visuales según su progreso (umbrales en datos) y el modelo terminado al completarse.
- **FR-015**: Al elegir dónde colocar un edificio, el juego MUST mostrar una previsualización semitransparente en verde si la zona es válida y en rojo si no.
- **FR-016**: Un edificio que está produciendo MUST mostrar encima un indicador con icono y progreso.
- **FR-017**: Los edificios terminados MUST tener una animación discreta (humo o bandera en el centro urbano; bandera o aspas del molino en los demás según corresponda).
- **FR-018**: La granja MUST reflejar visualmente sus estados de cultivo (sembrada, creciendo, lista, agotada).

**Unidades y animación**

- **FR-019**: El aldeano MUST mirar en la dirección de su movimiento o de su objetivo, en 8 direcciones.
- **FR-020**: El aldeano MUST tener animaciones de reposo, caminar, talar, recoger bayas, picar, construir, cultivar y caminar con carga, y mostrar la carga (madera, comida, oro o piedra) mientras la lleva.
- **FR-021**: Al resolver el turno, todas las unidades que se mueven MUST recorrer su ruta casilla a casilla simultáneamente en lugar de cambiar de posición de golpe.
- **FR-022**: El jugador MUST poder elegir la velocidad de la animación del turno (normal, rápida) y saltarla.
- **FR-023**: La aparición de un aldeano nuevo MUST acompañarse de un efecto breve.

**Respuesta visual**

- **FR-024**: Cada unidad o edificio seleccionado MUST mostrar una elipse con el color de su jugador; al pasar el ratón por un objeto se MUST resaltar, y la casilla bajo el cursor MUST estar marcada.
- **FR-025**: Al dar una orden de movimiento, el juego MUST mostrar la ruta prevista y la casilla donde terminará la unidad este turno.
- **FR-026**: Al dar una orden de mover, recolectar, construir o fijar punto de reunión, MUST aparecer un marcador animado propio de cada tipo (bandera para el punto de reunión).
- **FR-027**: Al depositar recursos MUST aparecer un texto flotante con la cantidad, el nombre y el icono del recurso.
- **FR-028**: Las barras de progreso de construcción y producción MUST ser visibles sin tapar unidades ni objetos relevantes.
- **FR-029**: Debe haber efectos de polvo (aparecer o construir), astillas (talar) y chispas (picar).

**Interfaz**

- **FR-030**: La barra superior MUST mostrar iconos de los 4 recursos y la población (actual/máximo) con un aviso visual cuando se alcanza el máximo.
- **FR-031**: El panel de selección MUST mostrar retrato, nombre, estado (vida o carga) y botones con icono y coste para aldeano, casa, campamentos, granja, punto de reunión y cancelar.
- **FR-032**: La interfaz MUST tener animaciones discretas: aparición de paneles, botón pulsado y recurso que cambia; con estilo de paneles de madera o piedra coherente con el mundo.

**Presentación frente a simulación y rendimiento**

- **FR-033**: Todo lo anterior MUST ser solo presentación: las reglas, el estado de la partida, el guardado y la resolución de turnos no cambian, y ningún test de reglas depende de las animaciones.
- **FR-034**: Saltar o acelerar las animaciones MUST dejar exactamente el mismo estado de partida que verlas completas.
- **FR-035**: Todo recurso gráfico MUST ser propio del proyecto (sin arte de terceros ni de juegos comerciales) y la lista de créditos debe reflejarlo.

### Key Entities

- **Modelo de arte**: elemento visual del juego (terreno, árbol, edificio, aldeano, efecto, icono) con sus variantes y estados, generado por un script propio y compartiendo cámara, escala y luz comunes.
- **Hoja de sprites / animación**: conjunto de imágenes de un modelo para un estado y, si procede, una dirección (8 para unidades), con su duración y repetición.
- **Estado visual**: aspecto de un recurso, obra o granja derivado de su cantidad restante o progreso mediante umbrales en datos.
- **Color de equipo**: color de cada jugador aplicado a zonas marcadas del modelo, a la elipse de selección y a los indicadores.
- **Animación de turno**: secuencia visual que representa lo resuelto en el turno (recorridos, acciones, efectos, textos flotantes) con velocidad elegible o salto; no modifica el estado.
- **Elemento de respuesta visual**: selección, resaltado, previsualización de ruta o colocación, marcador de orden, texto flotante, barra de progreso.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: En una captura del mapa inicial no queda ninguna forma provisional (rombos de color o círculos): el 100% de terreno, recursos, edificios y unidades usa el arte propio.
- **SC-002**: En una prueba con jugadores nuevos, al menos el 90% identifica sin ayuda a zoom normal un aldeano, un árbol, una mina de oro, una de piedra y de qué jugador es cada edificio y unidad.
- **SC-003**: Generar el mapa dos veces con la misma semilla produce una distribución de variaciones idéntica en el 100% de las casillas.
- **SC-004**: El 100% de los edificios ocupa exactamente su huella y el orden de profundidad es correcto en el 100% de los casos de prueba con unidades pasando por detrás de edificios y recursos.
- **SC-005**: Resolver un turno con todas las unidades en movimiento dura por defecto 1,5 s o menos en velocidad normal, y "saltar" muestra el estado final al instante.
- **SC-006**: Para cualquier secuencia de órdenes y semilla, el estado de partida tras el turno es idéntico con animación normal, rápida o saltada en el 100% de los casos.
- **SC-007**: El juego mantiene 60 fotogramas por segundo en escritorio y al menos 30 en el navegador en el mapa inicial, incluida la resolución del turno, sin tirones perceptibles.
- **SC-008**: El tamaño total de la versión web queda por debajo de 60 MB.
- **SC-009**: Ejecutar dos veces el comando de regeneración sin cambios produce imágenes idénticas en el 100% de los modelos.
- **SC-010**: Una persona del equipo puede añadir un modelo nuevo siguiendo `docs/ART.md` en una sola sesión de trabajo, sin tocar la simulación.
- **SC-011**: Los tests de reglas existentes siguen pasando sin modificar y sin depender de las animaciones.

## Assumptions

- Se parte de las specs 001–005 (escenario, producción, casas, campamentos y granjas); esta feature no cambia sus reglas y depende de 005 para el arte de la granja.
- El pipeline usa Blender en modo sin interfaz, con `knight.py` y `compose.py` del proyecto `caballero-procedural` como punto de partida; los detalles de herramienta, formatos y atlas se deciden en `plan.md`.
- La cámara única (ortográfica, inclinación 60°, giro 45°) produce proyección 2:1 que encaja con casillas de 64×32.
- Solo hay un jugador humano con interfaz; los colores de equipo son los existentes.
- Fuera de alcance: unidades y edificios militares (009–010), niebla de guerra (007), menús (008), sonido y música, y variantes por civilización.
- Las animaciones opcionales del catálogo (oleaje del agua, destello del oro, balanceo de árboles) son deseables, pero su ausencia no impide dar la feature por cumplida.
- El orden de implementación sugerido en el issue (pipeline y terreno → edificios → aldeano → respuesta visual → interfaz → pulido) se refleja en las prioridades y se concretará en `plan.md` y `tasks.md`.
