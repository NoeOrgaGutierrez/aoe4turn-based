# Feature Specification: Movimiento libre de unidades

**Feature Branch**: `feature/issue-165-20261215-0905`

**Created**: 2026-12-15

**Status**: Draft

**Input**: User description: "Issue #165 — Movimiento libre de unidades sin cuadrícula y paso entre edificios. Como jugador quiero que las unidades se muevan libremente por el mapa, sin ir de casilla en casilla de forma visible, y que puedan pasar por los huecos entre edificios en lugar de rodearlos. La cuadrícula solo se usa para colocar edificios."

## Clarifications

### Session 2026-12-15

**Resueltas por defecto (propuestas del issue; Noe puede ajustarlas en `/speckit-clarify`):**

- Las unidades tienen una **posición continua** (no están ligadas al centro de una casilla). La cuadrícula sigue existiendo para colocar edificios y para saber qué terreno y recursos hay, pero el jugador no la ve al mover unidades.
- **Alcance por turno**: se mantiene el mismo número que hoy (aldeano 4, explorador 8, valores como datos), pero medido como **distancia real** recorrida (en unidades de casilla), no como número de casillas. Un movimiento en diagonal ya no cuesta "1 casilla": cuesta lo que mide de verdad.
- **Tamaño de las unidades**: todas las unidades actuales tienen el mismo radio pequeño (dato ajustable, menor que media casilla). Ese radio decide si una unidad cabe por un hueco.
- **Obstáculos**: un edificio o recurso bloquea solo la parte que ocupa realmente, no una casilla "entera" a efectos de paso. **Las unidades SIEMPRE pueden pasar entre edificios** (decisión de Noe): el arte ya dibuja los edificios separados, así que incluso dos edificios en casillas contiguas dejan entre sí un paso libre por el que cabe una unidad. La zona que bloquea cada edificio es su forma real, algo más pequeña que su casilla, de modo que nunca hay paredes infranqueables formadas solo por edificios contiguos. El paso mínimo garantizado entre dos obstáculos (dato ajustable) es al menos el diámetro de la unidad.
- **Colisión entre unidades**: las unidades se tratan como círculos que no pueden solaparse. Si dos van al mismo punto, la primera en llegar se queda en el punto y la otra se detiene pegada a ella. El orden de llegada es determinista (desempate: id menor).
- **Enemigos de la IA**: se mueven con las mismas reglas que las unidades del jugador.
- **Destino ocupado o no transitable**: la orden no se rechaza; la unidad llega al punto libre alcanzable más cercano al destino pedido (como hoy, pero sin encajar en casillas).
- **Edificios transitables** (por ejemplo, las granjas de la spec 005) siguen siendo transitables y no bloquean el paso.
- Las acciones de recolectar, depositar, construir y cultivar siguen siendo las mismas; solo cambia cómo se llega a ellas (una unidad actúa cuando está **a distancia de alcance** del objetivo, no cuando está en una casilla adyacente).
- La constitución dice «movimiento en 8 direcciones sobre casillas cuadradas lógicas». Este cambio la contradice, así que requiere una **enmienda por PR** (se decide y justifica en `plan.md`; versión MINOR o MAJOR según cómo se redacte).
- No entran: combate, formaciones, nuevas unidades, costes de terreno distintos, cambios de arte (salvo que el sprite se mueva con suavidad) ni cambios en la colocación de edificios.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Mover una unidad libremente a un punto (Priority: P1)

El jugador selecciona una unidad y le ordena ir a un punto del mapa. La unidad se desplaza de forma continua en línea recta, sin saltos de casilla ni limitación a 8 direcciones, y se queda exactamente en el punto pedido.

**Why this priority**: Es la base del cambio. Sin posición continua y movimiento por distancia real no se puede construir nada más.

**Independent Test**: Con un mapa sin obstáculos, ordenar a una unidad ir a un punto que no esté en el centro de una casilla y que no esté alineado en 8 direcciones; resolver turnos y comprobar su trayectoria y su posición final.

**Acceptance Scenarios**:

1. **Given** una unidad seleccionada y un camino libre, **When** el jugador le ordena ir a un punto cualquiera del mapa, **Then** la unidad se desplaza en línea recta hacia él, sin limitarse a 8 direcciones.
2. **Given** una unidad que llega a su destino, **When** termina el movimiento, **Then** se queda en el punto pedido (no se encaja en el centro de una casilla), salvo que esté ocupado por otra unidad u obstáculo.
3. **Given** un destino más lejano que el alcance por turno, **When** se resuelve un turno, **Then** la unidad avanza como máximo su alcance medido en distancia real y continúa en los turnos siguientes hasta llegar.
4. **Given** un movimiento en diagonal y otro ortogonal de la misma longitud real, **When** se resuelve el turno, **Then** ambos consumen el mismo alcance.
5. **Given** el modo normal de juego, **When** se muestra el mapa, **Then** no se ve ninguna cuadrícula de movimiento y el sprite se mueve de forma suave, sin saltos de casilla.
6. **Given** el mismo estado y la misma semilla, **When** se resuelve el turno dos veces, **Then** el resultado es idéntico.

---

### User Story 2 - Pasar por los huecos entre edificios (Priority: P1)

La unidad pasa por entre obstáculos cuando físicamente cabe, en lugar de dar toda la vuelta, y rodea lo que no se puede cruzar.

**Why this priority**: Es la queja concreta del jugador: con muchos edificios juntos, hoy hay que rodearlos por completo. Depende de la historia 1.

**Independent Test**: Colocar dos edificios en casillas contiguas y ordenar cruzar al otro lado; comprobar que la ruta pasa por el paso entre ellos y no los rodea. Repetir con edificios separados por una o más casillas.

**Acceptance Scenarios**:

1. **Given** dos edificios separados por un hueco por el que cabe físicamente una unidad, **When** se ordena a la unidad cruzar al otro lado, **Then** pasa por el hueco sin rodear los edificios.
2. **Given** edificios en casillas contiguas, **When** se ordena cruzar, **Then** la unidad pasa por el paso que queda entre ellos (nunca los atraviesa ni los trata como una pared).
3. **Given** cualquier par de edificios, **When** se ordena cruzar entre ellos, **Then** el paso entre ambos nunca es más estrecho que el diámetro de la unidad, así que siempre cabe.
4. **Given** un destino completamente rodeado de obstáculos sin camino, **When** se da la orden, **Then** la unidad llega al punto alcanzable más cercano y no se queda bloqueada.
5. **Given** la colocación de un edificio, **When** el jugador lo coloca, **Then** sigue haciéndolo sobre casillas de una cuadrícula visible solo en ese momento.

---

### User Story 3 - Varias unidades sin superponerse ni bloquearse (Priority: P2)

Las unidades colisionan entre sí. Si varias van al mismo sitio, la primera en llegar ocupa el punto y las demás se quedan pegadas a ella, sin solaparse ni bloquearse indefinidamente.

**Why this priority**: Evita que las unidades se apilen, pero el juego es jugable con una sola unidad moviéndose. Depende de la historia 1.

**Independent Test**: Ordenar a un grupo ir al mismo punto y comprobar que ninguna se solapa, que la primera llega al punto exacto y que el resto se coloca alrededor en un número de turnos finito.

**Acceptance Scenarios**:

1. **Given** dos unidades yendo al mismo punto, **When** llegan, **Then** la primera se queda en el punto y la otra queda pegada a ella, sin superponerse.
2. **Given** un grupo de unidades con destino común, **When** se resuelven los turnos, **Then** todas acaban quietas sin solaparse y ninguna queda bloqueada indefinidamente.
3. **Given** dos unidades que se cruzan en sentido contrario por un paso estrecho, **When** se resuelve el turno, **Then** no se atraviesan y el resultado es determinista.
4. **Given** una unidad parada que estorba el camino de otra, **When** hay espacio para rodearla, **Then** la otra unidad la rodea.

---

### User Story 4 - Las acciones existentes siguen funcionando (Priority: P2)

Recolectar, depositar, construir y cultivar granjas funcionan con el nuevo movimiento, y la niebla de guerra y el guardado/carga se calculan con posiciones continuas.

**Why this priority**: Garantiza que el cambio no rompe el juego actual. Depende de la historia 2.

**Independent Test**: Ejecutar los escenarios de recolección, depósito, obra y granja de las specs 001–005 y de visión de la 007, y guardar y cargar una partida con unidades en posiciones no centradas.

**Acceptance Scenarios**:

1. **Given** un aldeano con orden de recolectar, **When** llega a alcance del recurso, **Then** recolecta y, con la carga llena, va a depositar al punto de depósito más cercano y vuelve.
2. **Given** una orden de construir, **When** el aldeano llega a alcance de la obra, **Then** aporta su esfuerzo y la obra avanza como antes.
3. **Given** un aldeano asignado a una granja, **When** se resuelven turnos, **Then** trabaja y deposita como antes.
4. **Given** unidades en posiciones no centradas en casillas, **When** se calcula la niebla de guerra, **Then** las casillas visibles son las que caen en el radio de visión medido desde la posición real de la unidad.
5. **Given** una partida con unidades a mitad de camino, **When** se guarda y se carga, **Then** posiciones, destinos y rutas se restauran exactamente.
6. **Given** un turno de la IA en un mapa estándar, **When** se resuelve, **Then** tarda menos de 2 segundos.

---

### Edge Cases

- Destino fuera del mapa o en una casilla nunca vista (spec 007): fuera del mapa se lleva al punto válido más cercano; moverse a casillas nunca vistas sigue permitido.
- Un recurso se agota o una obra se completa y el camino de una unidad cambia: la ruta se recalcula en el siguiente turno.
- Un edificio nuevo se coloca encima de una unidad parada o sobre su ruta: la unidad se aparta al punto libre más cercano y la ruta se recalcula.
- Una unidad recibe una orden nueva a mitad de movimiento: parte de su posición actual, sin saltar a una casilla.
- Unidad rodeada por otras unidades y obstáculos sin salida: espera sin moverse, sin errores ni bucles.
- Dos unidades llegan al mismo punto en el mismo turno: gana la de id menor y la otra se queda pegada.
- Destino a distancia exactamente igual al alcance por turno: llega ese mismo turno.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Las unidades MUST tener una posición continua que no se limita al centro de una casilla.
- **FR-002**: Una unidad con orden de mover MUST desplazarse hacia el destino en línea recta o por la ruta más corta, sin limitarse a 8 direcciones.
- **FR-003**: El alcance de movimiento por turno MUST medirse como distancia real recorrida; el movimiento diagonal y el ortogonal de igual longitud consumen lo mismo.
- **FR-004**: Una unidad MUST continuar hacia su destino en los turnos siguientes si no llega en uno.
- **FR-005**: Al llegar, la unidad MUST quedarse en la posición pedida, salvo que esté ocupada por otra unidad u obstáculo, en cuyo caso se queda en el punto libre alcanzable más cercano.
- **FR-006**: Las unidades MUST tener un radio de colisión (dato, igual para todas las actuales) y MUST NOT solaparse entre sí ni con obstáculos.
- **FR-007**: Un edificio o recurso MUST bloquear el paso solo en la parte que ocupa realmente.
- **FR-008**: Una unidad MUST poder pasar siempre entre dos edificios, incluso en casillas contiguas: la forma que bloquea cada edificio se define de modo que el paso entre ambos sea al menos el diámetro de la unidad. MUST NOT atravesar el cuerpo de un edificio.
- **FR-009**: Si no hay camino al destino, la unidad MUST ir al punto alcanzable más cercano y no quedarse bloqueada.
- **FR-010**: Si varias unidades van al mismo sitio, la primera en llegar MUST quedarse en el punto y las demás MUST quedarse pegadas a ella; el desempate es por id menor.
- **FR-011**: Un grupo de unidades con destino común MUST acabar quieto sin solaparse en un número finito de turnos.
- **FR-012**: La colocación de edificios MUST seguir haciéndose sobre casillas de una cuadrícula, que solo se muestra mientras se coloca.
- **FR-013**: En el modo normal de juego MUST NOT mostrarse ninguna cuadrícula de movimiento, y el sprite de la unidad MUST moverse sin saltos de casilla.
- **FR-014**: Recolectar, depositar, construir y cultivar granjas MUST seguir funcionando; la unidad actúa al estar a distancia de alcance del objetivo.
- **FR-015**: La niebla de guerra MUST calcularse con el radio de visión medido desde la posición real de cada unidad.
- **FR-016**: Las unidades de la IA enemiga MUST usar las mismas reglas de movimiento.
- **FR-017**: La resolución del turno MUST ser determinista a partir del estado y de la semilla.
- **FR-018**: El estado de la partida (posiciones, destinos y rutas) MUST poder guardarse y restaurarse exactamente.
- **FR-019**: Las reglas "gana el id menor por casilla" y "distancia Chebyshev en casillas" de la spec 001 MUST sustituirse por las reglas de este documento, y las specs 001, 005, 006 y 007 MUST actualizarse donde dependan de ellas.
- **FR-020**: La enmienda de la constitución (restricción de movimiento) MUST hacerse por PR antes o junto con la implementación.

### Key Entities

- **Unidad**: posición continua, radio de colisión, alcance por turno y destino/ruta actual.
- **Obstáculo**: edificio o recurso con la forma real de la zona que ocupa; los transitables (como las granjas) no bloquean.
- **Destino**: punto del mapa pedido por el jugador y punto final real alcanzado.
- **Cuadrícula de edificios**: casillas usadas solo para colocar edificios y para el terreno y los recursos.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: En el 100% de las órdenes en terreno libre, la unidad llega a la posición pedida con un error menor que una décima de casilla.
- **SC-002**: En un escenario con un hueco que cabe, la distancia recorrida por la ruta es al menos un 30% menor que rodeando los edificios.
- **SC-003**: En ningún turno de las pruebas dos unidades quedan solapadas ni atraviesan un obstáculo.
- **SC-004**: En grupos de hasta 20 unidades con destino común, todas quedan quietas en menos de 10 turnos y ninguna queda bloqueada.
- **SC-005**: Dos ejecuciones con el mismo estado y semilla producen resultados idénticos en el 100% de los casos.
- **SC-006**: El turno de la IA en un mapa estándar se resuelve en menos de 2 segundos.
- **SC-007**: Todos los escenarios de aceptación de las specs 001–005 y 007 que se ven afectados siguen pasando tras adaptar sus reglas.
- **SC-008**: Un jugador no ve cuadrícula de movimiento ni saltos de casilla en el modo normal de juego.

## Assumptions

- Los valores (alcance por turno, radio de colisión, alcance de acción) son datos ajustables sin tocar código.
- Se entregará en cuatro historias, cada una en su PR: (1) movimiento libre a un punto, (2) rutas entre obstáculos, (3) varias unidades, (4) adaptar acciones, guardado y niebla.
- La IA enemiga ya existe y solo cambia su forma de moverse.
- El plan decidirá la representación interna exacta (posiciones continuas frente a rejilla fina invisible) siempre que cumpla este comportamiento.
