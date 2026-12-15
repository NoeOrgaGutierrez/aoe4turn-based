# Feature Specification: Escenario inicial y recolección básica

**Feature Branch**: `feature/001-escenario-inicial`

**Created**: 2026-12-10

**Status**: Draft

**Input**: User description: "El bucle jugable tiene que ser como el de un RTS histórico clásico, pero por
turnos. Para hacer una base, sin civilizaciones y yendo muy poco a poco: apareces en el mapa con el centro
urbano ya creado y unos pocos aldeanos, para poder empezar a coger recursos."

## Clarifications

### Session 2026-12-10

**Resueltas por defecto (valores razonables, ajustables como datos):**

- Movimiento en 8 direcciones sobre casillas cuadradas lógicas (constitución); sin costes de terreno distintos en esta feature.
- El centro urbano ocupa 3×3 casillas. Un aldeano deposita desde cualquier casilla adyacente (8 vecinas del borde) del edificio.
  *(Spec 165: se deposita a distancia ≤ `reach` del borde real de la huella; igual con recursos y obras.)*
- "Distancia" a recursos (FR-003) = distancia en casillas desde el borde del centro urbano hasta la casilla más cercana del recurso.
- Un "bosque" son al menos 8 árboles contiguos; un "grupo de bayas" son al menos 5 arbustos; cada árbol tiene 100 de madera, cada arbusto 100 de comida, cada mina 800 de oro o piedra.
- Orden de resolución: los aldeanos se procesan en orden ascendente de id; el estado del turno se calcula de forma determinista a partir de ese orden y la semilla.
- Extracción: la cantidad extraída por turno es el mínimo entre la tasa, el hueco libre de la carga y la cantidad restante del recurso.
- Un aldeano lleva un solo tipo de recurso a la vez.
- Varios aldeanos pueden recolectar del mismo recurso si hay casillas adyacentes libres; si no, esperan en su sitio.
- Al agotarse un recurso, varios aldeanos eligen el siguiente más cercano en orden de id; el empate de distancia se resuelve por menor coordenada (y, luego x).
- Órdenes dadas durante la resolución del turno se ignoran sin mensaje; la interfaz queda bloqueada visualmente (cursor de espera).
- SC-001 se verifica con una prueba de usabilidad informal; SC-003 se mide en un equipo de escritorio medio de referencia.

**Resueltas por Noe (todas con la opción A):**

1. Conflicto por una casilla → gana el aldeano de id menor; el otro se redirige a la casilla libre más cercana a su destino.
   > **Nota (spec 165)**: ya no hay «id menor por casilla»: las posiciones son continuas y las unidades chocan por
   > radio (círculos). Una unidad se detiene al tocar a otra y rodea o espera (FR-010 y FR-011 de la spec 165).
2. Movimiento sobrante al llegar → si llega al recurso o al centro urbano con movimiento sobrante, actúa (recolecta/deposita) en ese mismo turno.
3. Destino no transitable → la orden se redirige a la casilla libre más cercana (empate: menor y, luego menor x); no se rechaza.
4. Recolectar otro tipo con carga parcial → deposita primero en el centro urbano y luego va al nuevo recurso.
5. Coste del movimiento diagonal → cuesta 1 casilla, igual que el ortogonal (distancia de Chebyshev).
   > **Nota (spec 165)**: sustituido. El movimiento es libre en cualquier dirección y gasta longitud real
   > (euclídea) de recorrido: `move_per_turn` es una distancia en casillas (FR-001 y FR-002 de la spec 165).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Empezar una partida (Priority: P1)

El jugador inicia una partida nueva y ve un mapa isométrico con terreno, árboles, arbustos de bayas,
una mina de oro y una mina de piedra. En el centro de su zona está su centro urbano y, a su alrededor,
sus aldeanos iniciales. En pantalla ve sus reservas de comida, madera, oro y piedra, y el número de
turno. Puede desplazar y acercar o alejar la cámara para explorar el mapa.

**Why this priority**: Es la base visible sobre la que se construye todo lo demás. Sin ella no hay nada
que probar.

**Independent Test**: Se inicia una partida y se comprueba que aparecen el mapa, el centro urbano, los
aldeanos, los recursos del mapa y el panel de reservas, y que la cámara se mueve.

**Acceptance Scenarios**:

1. **Given** el menú o la escena inicial, **When** el jugador inicia una partida, **Then** aparece un mapa
   isométrico con el centro urbano del jugador, 6 aldeanos junto a él y el turno 1.
2. **Given** una partida recién iniciada, **When** el jugador mira el panel de recursos, **Then** ve las
   reservas iniciales de comida, madera, oro y piedra.
3. **Given** una partida recién iniciada, **When** el jugador mira el entorno de su centro urbano, **Then**
   encuentra a corta distancia al menos un bosque, un grupo de arbustos de bayas, una mina de oro y una
   mina de piedra.
4. **Given** una partida en curso, **When** el jugador arrastra o usa los bordes o teclas de cámara y la
   rueda del ratón, **Then** la vista se desplaza y hace zoom sin salirse de los límites del mapa.

---

### User Story 2 - Mover aldeanos y pasar turno (Priority: P1)

El jugador selecciona un aldeano (o varios) y ordena moverlo a una casilla. La orden queda registrada y
se muestra la ruta prevista. Al pulsar "Terminar turno", todas las órdenes se resuelven: cada aldeano
avanza por su ruta hasta su límite de movimiento por turno. Si no llega, continúa automáticamente en los
turnos siguientes sin que haya que volver a ordenarlo.

**Why this priority**: Es el núcleo de la traducción de tiempo real a turnos: dar órdenes y verlas
ejecutarse al pasar turno.

**Independent Test**: Se selecciona un aldeano, se le ordena ir a una casilla lejana, se pasan turnos y
se comprueba que avanza su máximo por turno hasta llegar.

**Acceptance Scenarios**:

1. **Given** un aldeano sin órdenes, **When** el jugador hace clic sobre él, **Then** queda seleccionado
   y se ve resaltado junto con la información de la unidad.
2. **Given** un aldeano seleccionado, **When** el jugador hace clic derecho en una casilla transitable,
   **Then** se muestra la ruta prevista y cuántos turnos tardará.
3. **Given** un aldeano con una orden de movimiento, **When** el jugador termina el turno, **Then** el
   aldeano avanza como máximo su movimiento por turno a lo largo de la ruta y el contador de turno sube
   en 1.
4. **Given** un aldeano cuyo destino está a más de un turno, **When** se pasan los turnos necesarios,
   **Then** llega al destino sin nuevas órdenes.
5. **Given** un aldeano seleccionado, **When** el jugador ordena moverse a una casilla no transitable
   (árbol, mina, agua o edificio), **Then** la orden se redirige a la casilla libre más
   cercana (empate: menor y, luego menor x).
6. **Given** varios aldeanos seleccionados con arrastre, **When** el jugador ordena moverse, **Then**
   todos reciben la orden y ocupan casillas distintas al llegar.

---

### User Story 3 - Recolectar recursos (Priority: P2)

El jugador ordena a un aldeano recolectar de un recurso (árbol, bayas, oro o piedra). Al terminar cada
turno, el aldeano recoge una cantidad hasta llenar su capacidad de carga; entonces vuelve solo al centro
urbano, deposita la carga (que se suma a las reservas del jugador) y regresa al mismo recurso, repitiendo
el ciclo turno tras turno hasta que el recurso se agote o reciba otra orden.

**Why this priority**: Cierra el primer bucle jugable (ordenar, pasar turno, ver crecer las reservas).
Depende de las historias 1 y 2.

**Independent Test**: Se ordena a un aldeano recolectar madera, se pasan turnos y se comprueba que las
reservas de madera suben y que el árbol pierde cantidad.

**Acceptance Scenarios**:

1. **Given** un aldeano seleccionado, **When** el jugador hace clic derecho sobre un recurso, **Then** el
   aldeano recibe la orden de recolectar y se muestra hacia dónde va.
2. **Given** un aldeano junto al recurso que recolecta, **When** termina el turno, **Then** su carga
   aumenta según la tasa de recolección de ese recurso sin superar su capacidad.
3. **Given** un aldeano con la carga llena, **When** pasan los turnos, **Then** vuelve al centro urbano,
   la carga se suma a las reservas del tipo correcto y regresa al recurso.
4. **Given** un recurso con cantidad restante, **When** un aldeano extrae de él, **Then** su cantidad
   restante baja en lo mismo que gana el aldeano.
5. **Given** un recurso que se agota, **When** el aldeano extrae lo último, **Then** el recurso desaparece
   del mapa y el aldeano pasa al recurso del mismo tipo más cercano; si no hay ninguno, deposita lo que
   lleva y queda inactivo.
6. **Given** un aldeano con carga parcial, **When** recibe otra orden, **Then** conserva la carga y, si la nueva orden es recolectar otro tipo
   de recurso, primero la deposita en el centro urbano y después va al nuevo recurso.
7. **Given** un aldeano que llega al recurso o al centro urbano con movimiento sobrante en el turno,
   **When** se resuelve el turno, **Then** recolecta o deposita en ese mismo turno.

---

### Edge Cases

- Dos aldeanos quieren entrar en la misma casilla en el mismo turno: entra el de id menor y el otro se
  redirige a la casilla libre más cercana a su destino, sin que se superpongan.
  *(Spec 165: sustituido por colisión circular entre unidades; ver la nota de las clarificaciones.)*
- Movimiento diagonal: cuesta 1 casilla, igual que el ortogonal (los 4 de movimiento por turno son
  4 pasos en cualquiera de las 8 direcciones).
  *(Spec 165: sustituido por movimiento libre con longitud euclídea; ver la nota de las clarificaciones.)*
- El jugador termina el turno sin dar órdenes: el turno avanza y los aldeanos con órdenes persistentes
  (recolectar, moverse) siguen trabajando.
- Varios aldeanos recolectan del mismo recurso: cada uno extrae su parte hasta agotarlo; ninguno extrae
  cantidad que ya no queda.
- Un aldeano no encuentra ruta a su destino: la orden se cancela y queda inactivo en su sitio.
- El jugador intenta seleccionar o dar órdenes mientras se resuelve el turno: se ignoran hasta que la
  resolución termina.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: El juego MUST generar un mapa isométrico de casillas con terreno transitable y recursos
  (árboles, bayas, oro y piedra), cada recurso con una cantidad finita.
- **FR-002**: El juego MUST colocar al inicio un centro urbano del jugador y 6 aldeanos en casillas libres
  adyacentes.
- **FR-003**: El juego MUST garantizar al menos un bosque, un grupo de bayas, una mina de oro y una mina de
  piedra a una distancia máxima de 10 casillas del centro urbano.
- **FR-004**: El jugador MUST poder desplazar la cámara y hacer zoom dentro de los límites del mapa.
- **FR-005**: El jugador MUST poder seleccionar uno o varios aldeanos (clic y arrastre) y deseleccionarlos.
- **FR-006**: El jugador MUST poder ordenar a los aldeanos seleccionados moverse a una casilla o recolectar
  un recurso con clic derecho.
- **FR-007**: El juego MUST mostrar la ruta prevista y los turnos estimados de una orden de movimiento.
- **FR-008**: Las órdenes MUST ejecutarse al terminar el turno, no al darlas.
- **FR-009**: Las órdenes MUST ser persistentes: siguen ejecutándose turno tras turno hasta completarse,
  cancelarse o ser sustituidas.
- **FR-010**: Cada aldeano MUST tener un movimiento máximo por turno, una capacidad de carga y una tasa de
  recolección por tipo de recurso, definidos como datos configurables.
- **FR-011**: Un aldeano con carga llena MUST volver automáticamente al centro urbano, depositar y regresar
  al recurso.
- **FR-012**: Las reservas del jugador MUST actualizarse solo cuando la carga se deposita en el centro
  urbano.
- **FR-013**: Un recurso agotado MUST desaparecer y su casilla volverse transitable.
- **FR-014**: Dos unidades MUST NOT ocupar la misma casilla al terminar la resolución de un turno.
- **FR-015**: El juego MUST mostrar en todo momento el turno actual y las reservas de comida, madera, oro
  y piedra.
- **FR-016**: La resolución de un turno MUST dar siempre el mismo resultado a partir del mismo estado y la
  misma semilla.

### Key Entities

- **Partida**: número de turno, semilla del mapa, jugador y mapa.
- **Mapa**: tamaño y casillas; cada casilla tiene un tipo de terreno y si es transitable.
- **Nodo de recurso**: tipo (comida/madera/oro/piedra), posición y cantidad restante.
- **Jugador**: reservas de cada recurso, edificios y unidades.
- **Centro urbano**: edificio del jugador que ocupa varias casillas y sirve de punto de depósito.
- **Aldeano**: posición, orden actual, ruta, tipo y cantidad de carga, movimiento por turno, capacidad y
  tasas de recolección.
- **Orden**: tipo (mover, recolectar), objetivo y estado (pendiente, en curso, completada, cancelada).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Un jugador nuevo puede iniciar una partida y tener a sus 6 aldeanos recolectando en menos de
  2 minutos sin instrucciones.
- **SC-002**: Tras 10 turnos con los 6 aldeanos recolectando, las reservas del jugador han aumentado y la
  suma depositada coincide exactamente con lo extraído de los recursos.
- **SC-003**: Al terminar el turno, la resolución y sus animaciones se completan en menos de 2 segundos.
- **SC-004**: Repetir la misma partida con la misma semilla y las mismas órdenes produce el mismo estado
  al final de cada turno en el 100% de los casos.
- **SC-005**: En ningún turno quedan dos unidades en la misma casilla.

## Assumptions

- Solo hay un jugador humano y no hay enemigos, IA, niebla de guerra ni condición de victoria en esta
  feature; se añadirán en specs posteriores.
- No hay civilizaciones: todos los valores son genéricos y viven en datos editables.
- No se pueden crear aldeanos, construir edificios ni investigar tecnologías todavía (siguientes specs).
- Los valores iniciales (configurables) son: mapa de 64×64 casillas, 6 aldeanos, reservas iniciales de
  200 de cada recurso, movimiento de 4 casillas por turno, capacidad de carga de 10 y tasa de recolección
  de 5 por turno para cualquier recurso. Se ajustarán al equilibrar.
- Modelo de turnos: el jugador da órdenes durante su turno y todo se ejecuta al pulsar "Terminar turno"
  (resolución simultánea), lo más parecido a un RTS en tiempo real dividido en pasos.
- El arte es provisional (formas simples o recursos CC0) y cumple el principio de originalidad.
- Control con ratón y teclado; el soporte táctil queda fuera.
