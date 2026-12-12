# Feature Specification: Campamentos de recursos como puntos de depósito

**Feature Branch**: `feature/004-campamentos-recursos`

**Created**: 2026-12-12

**Status**: Draft

**Input**: User description: "Issue #20 — 004 Campamentos de recursos como puntos de depósito. Como jugador quiero construir un campamento maderero, un molino y un campamento minero cerca de los recursos para que los aldeanos depositen más cerca. Cada campamento acepta solo sus tipos de recurso (madera; comida; oro y piedra). Los aldeanos depositan en el punto de depósito válido más cercano. Los recolectores tardan menos turnos en completar cada ciclo cuando hay un campamento cerca. Hoja de ruta: versión 0.2 Economía, orden 004."

## Clarifications

### Session 2026-12-12

**Resueltas por defecto (valores razonables, ajustables como datos; a confirmar por Noe en `/speckit-clarify`):**

- Hay tres edificios de depósito nuevos, además del centro urbano (que acepta los cuatro recursos):
  - **Campamento maderero**: acepta madera.
  - **Molino**: acepta comida.
  - **Campamento minero**: acepta oro y piedra.
- Se construyen igual que la casa (spec 003): un aldeano ordena la obra sobre una zona libre, se paga el coste al ordenarla, el progreso avanza con "aldeano-turno" y varios aldeanos la aceleran. Se reutilizan las reglas de obra, cancelación, reembolso y máximo de constructores.
- Huella de cada campamento: 2×2 casillas (dato del edificio). Se aplican las mismas reglas de colocación que la casa.
- Coste provisional de cada campamento: 100 de madera. Esfuerzo provisional: 4 aldeano-turno. Valores como datos, ajustables sin tocar código.
- Un campamento no suma población, no tiene salud y no puede ser atacado ni destruido en esta feature.
- Un aldeano deposita desde cualquier casilla adyacente a la huella del edificio (igual que en el centro urbano, spec 001). Una obra de campamento sin terminar NO acepta depósitos.
- "Punto de depósito válido más cercano": entre los edificios terminados del jugador que aceptan el tipo de recurso que lleva el aldeano, el de menor distancia de ruta desde la posición actual del aldeano; en caso de empate, se aplica un criterio determinista fijo (menor identificador de edificio).
- La reducción de turnos por ciclo es consecuencia de la menor distancia de viaje: no hay bonificación artificial de tasa de recolección ni de capacidad.
- Si el campamento al que se dirige un aldeano deja de ser válido (p. ej. se cancela una obra), el aldeano recalcula el punto de depósito más cercano al volver a necesitar depositar.
- No se añaden mejoras tecnológicas ni otros edificios de depósito (p. ej. mercado) en esta feature.
- La lista de edificios construibles, sus costes y los recursos que aceptan forman parte de los datos y del estado de la partida (se guarda y restaura).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Construir un campamento (Priority: P1)

El jugador selecciona un aldeano y elige construir un campamento maderero, un molino o un campamento minero en una zona libre de 2×2 casillas junto a los recursos. Si tiene madera suficiente, se descuenta el coste, el aldeano construye durante varios turnos y el campamento queda terminado.

**Why this priority**: Sin campamentos no existe ningún punto de depósito nuevo; es la base de la feature.

**Independent Test**: Con madera suficiente, se ordena un campamento maderero con un aldeano, se pasan los turnos necesarios y se comprueba que el edificio existe y está terminado.

**Acceptance Scenarios**:

1. **Given** un aldeano seleccionado y madera igual o superior al coste, **When** el jugador elige un tipo de campamento y una zona 2×2 válida, **Then** la madera baja exactamente en el coste y aparece la obra con barra de progreso.
2. **Given** madera inferior al coste, **When** el jugador mira las acciones de construcción, **Then** los tres campamentos aparecen desactivados mostrando su coste.
3. **Given** una zona 2×2 con alguna casilla ocupada, no transitable, con recurso o fuera del mapa, **When** el jugador intenta colocar un campamento, **Then** se rechaza sin gastar madera y se indica el motivo.
4. **Given** una obra de campamento en curso, **When** se resuelve el turno con N aldeanos construyendo, **Then** el progreso sube en N.
5. **Given** una obra a un turno de completarse, **When** se resuelve el turno, **Then** el campamento queda terminado y los constructores quedan inactivos.
6. **Given** una obra de campamento sin comenzar, **When** el jugador la cancela, **Then** se reembolsa la madera y las casillas quedan libres.

---

### User Story 2 - Depositar en el punto más cercano que acepte el recurso (Priority: P1)

Cuando un aldeano llena su carga, se dirige al punto de depósito terminado más cercano que acepte ese tipo de recurso, deposita y regresa a recolectar.

**Why this priority**: Es el comportamiento que da valor a los campamentos y el criterio central del issue.

**Independent Test**: Con un campamento maderero terminado más cerca de un árbol que el centro urbano, un aldeano que tala ese árbol deposita en el campamento y no en el centro urbano.

**Acceptance Scenarios**:

1. **Given** un campamento maderero terminado más cerca que el centro urbano, **When** un aldeano con madera llena necesita depositar, **Then** va al campamento y la madera se suma a las reservas al depositar.
2. **Given** un aldeano con oro, **When** el campamento maderero es el edificio más cercano, **Then** no deposita en él: va al campamento minero o al centro urbano, el más cercano que acepte oro.
3. **Given** un campamento minero que acepta oro y piedra, **When** aldeanos con oro y con piedra necesitan depositar, **Then** ambos pueden depositar en él.
4. **Given** un molino, **When** un aldeano lleva comida, **Then** puede depositar en el molino; si lleva madera, el molino no es una opción.
5. **Given** dos puntos de depósito válidos a igual distancia, **When** el aldeano elige, **Then** elige siempre el mismo (criterio determinista).
6. **Given** una obra de campamento sin terminar, **When** un aldeano necesita depositar, **Then** la obra no se considera punto de depósito.
7. **Given** un aldeano con carga parcial que recibe una orden de recolectar otro tipo de recurso, **When** hay un punto de depósito válido para la carga actual más cercano, **Then** deposita primero ahí y luego va al nuevo recurso.

---

### User Story 3 - Ciclos de recolección más cortos (Priority: P2)

El jugador nota que, con un campamento junto a los recursos, los aldeanos completan cada ciclo (recolectar, ir a depositar, volver) en menos turnos que depositando en el centro urbano.

**Why this priority**: Es el beneficio visible para el jugador, resultado directo de las dos historias anteriores.

**Independent Test**: Se mide el número de turnos de un ciclo completo con y sin campamento cercano, mismo recurso y mismo aldeano, y se comprueba que con campamento es menor.

**Acceptance Scenarios**:

1. **Given** un recurso lejos del centro urbano, **When** se mide el ciclo completo de un aldeano depositando en el centro urbano y luego con un campamento cerca, **Then** el ciclo con campamento dura menos turnos.
2. **Given** un campamento terminado, **When** el jugador mira los recursos, **Then** las reservas suben más rápido por aldeano y turno que antes.
3. **Given** un recurso ya adyacente al punto de depósito más cercano, **When** se construye un campamento más lejos, **Then** el ciclo no empeora (se sigue usando el más cercano).

---

### Edge Cases

- Un aldeano espera con carga llena y no existe ningún punto de depósito accesible que acepte su tipo: conserva la carga y no pierde recursos; reintenta al terminar un edificio válido.
- Dos aldeanos ordenan campamentos o casas en zonas que se solapan en el mismo turno: se aplica el orden de resolución de la spec 001; el primero la obtiene, el segundo recibe rechazo sin gastar madera.
- Varios aldeanos depositan a la vez en el mismo campamento: todos pueden depositar en el turno; las casillas adyacentes ocupadas se gestionan con las reglas de movimiento de la spec 001.
- El recurso al que recolecta el aldeano se agota: sigue las reglas de la spec 001 (busca el más cercano del mismo tipo) y recalcula el depósito más cercano.
- Se construye un campamento justo cuando un aldeano ya va de camino al centro urbano: mantiene su destino hasta depositar y recalcula en el siguiente ciclo.
- Un campamento construido en un lugar sin recursos cercanos es válido, pero sin ventaja; no se bloquea al jugador.
- Cancelar una obra de campamento mientras hay aldeanos que la tenían como depósito: nunca llegaba a serlo, por lo que no afecta a depósitos.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: El juego MUST ofrecer tres edificios construibles de depósito: campamento maderero, molino y campamento minero, definidos como datos (coste, esfuerzo, huella, máximo de constructores y recursos que aceptan).
- **FR-002**: Cada edificio de depósito MUST aceptar únicamente los tipos de recurso definidos en sus datos: maderero → madera; molino → comida; minero → oro y piedra. El centro urbano MUST seguir aceptando los cuatro tipos.
- **FR-003**: Los aldeanos MUST poder construir cada campamento con las mismas reglas de colocación, pago, cancelación, reembolso y construcción cooperativa que la casa (spec 003); la acción MUST mostrar su coste y estar desactivada sin madera suficiente.
- **FR-004**: Un campamento MUST ocupar su huella desde que se ordena la obra y MUST ser punto de depósito solo cuando esté terminado.
- **FR-005**: Cuando un aldeano necesite depositar, MUST elegir el punto de depósito terminado del jugador que acepte el tipo de recurso que lleva y tenga la menor distancia de ruta desde su posición; ante empate, MUST elegir según un criterio determinista fijo.
- **FR-006**: Un aldeano MUST depositar desde una casilla adyacente a la huella del edificio, y la carga MUST sumarse a las reservas del tipo correcto solo en el momento del depósito.
- **FR-007**: Un edificio MUST NOT aceptar depósitos de un tipo de recurso que no figure en sus datos; el aldeano MUST ignorarlo al elegir destino.
- **FR-008**: Si no hay ningún punto de depósito accesible que acepte el tipo del aldeano, este MUST conservar su carga sin perderla y reintentar cuando exista uno.
- **FR-009**: El HUD MUST permitir al jugador elegir cada tipo de campamento al construir y MUST diferenciar visualmente cada tipo de edificio terminado y en obra, con barra de progreso en la obra.
- **FR-010**: Los edificios de depósito y sus obras MUST formar parte del estado de la partida y ser serializables; la elección del punto de depósito MUST ser determinista a partir del estado y la semilla.
- **FR-011**: Añadir un nuevo tipo de edificio de depósito (otro conjunto de recursos aceptados) NO DEBE requerir cambiar código, solo datos.
- **FR-012**: La recolección y el depósito en el centro urbano existentes MUST seguir funcionando igual cuando no haya campamentos.

### Key Entities

- **Edificio de depósito**: edificio terminado del jugador con huella y lista de tipos de recurso que acepta (centro urbano, campamento maderero, molino, campamento minero).
- **Campamento**: edificio de depósito construible definido por datos (coste en madera, esfuerzo, huella de 2×2 = 4 casillas, máximo de constructores, recursos aceptados).
- **Obra de campamento**: campamento en construcción; posición, progreso, constructores y estado; no acepta depósitos.
- **Aldeano recolector**: aldeano con carga de un tipo, que decide su destino de depósito según el edificio válido más cercano.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Con un campamento del tipo adecuado construido junto a un recurso situado a más de 10 casillas del centro urbano, el ciclo completo de recolección de un aldeano dura al menos un 40% menos de turnos que depositando en el centro urbano.
- **SC-002**: El 100% de los depósitos va al punto válido más cercano que acepta el tipo de recurso que lleva el aldeano.
- **SC-003**: El 0% de los depósitos se realiza en un edificio que no acepta ese tipo de recurso ni en una obra sin terminar.
- **SC-004**: Las reservas de madera cuadran en el 100% de las secuencias de construcción y cancelación de campamentos (gasto y reembolso exactos); y la suma depositada coincide exactamente con lo extraído de los recursos.
- **SC-005**: Repetir una partida con la misma semilla y las mismas órdenes (incluidas construcciones de campamentos) produce el mismo estado al final de cada turno en el 100% de los casos.
- **SC-006**: Un jugador nuevo identifica, sin instrucciones, qué campamento construir para cada tipo de recurso en menos de 15 segundos, viendo solo los nombres e iconos de las acciones.
- **SC-007**: Resolver un turno con varios campamentos y todos los aldeanos activos sigue tardando menos de 2 segundos.

## Assumptions

- Se parte de las specs 001 (escenario, recolección, depósito en el centro urbano, orden de resolución), 002 (producción) y 003 (obras, construcción cooperativa, huella 2×2 y cancelación), que se reutilizan.
- Solo existen los tres campamentos descritos; mercado, almacenes y mejoras tecnológicas quedan para specs posteriores.
- Los nombres, iconos y arte de los edificios son propios (principio de Originalidad de la constitución); "campamento maderero", "molino" y "campamento minero" son nombres descriptivos provisionales.
- No hay combate ni destrucción de edificios en esta versión, por lo que un campamento terminado no desaparece.
- Los valores numéricos (coste 100 de madera, esfuerzo 4) son provisionales y se ajustan como datos sin tocar código.
- Solo hay un jugador humano con interfaz; la IA no construye campamentos en esta feature.
