# Feature Specification: Producir aldeanos en el centro urbano

**Feature Branch**: `feature/002-produccion-aldeanos`

**Created**: 2026-12-10

**Status**: Draft

**Input**: User description: "Issue #18 — 002 Producir aldeanos en el centro urbano. Como jugador quiero seleccionar mi centro urbano y encargar aldeanos, pagando comida, para tener más gente recolectando. Incluye cola de producción, aparición junto al centro urbano, punto de reunión y botón desactivado (mostrando el coste) sin comida suficiente. Hoja de ruta: versión 0.2 Economía, orden 002."

## Clarifications

### Session 2026-12-10

**Resueltas por defecto (valores razonables, ajustables como datos; a confirmar por Noe en `/speckit-clarify`):**

- Coste de un aldeano: 50 de comida. Tiempo de producción: 2 turnos por aldeano.
- La cola procesa un solo aldeano a la vez (en orden de entrada); el resto espera. Capacidad máxima de la cola: 5 aldeanos.
- El coste se paga al encargar. Si se cancela un encargo (de la cola, aún sin aparecer), se reembolsa el coste completo.
- Un turno de producción cuenta al resolver "Terminar turno"; un aldeano encargado en el turno N con tiempo 2 aparece al resolverse el turno N+1 (tras 2 resoluciones) y puede recibir órdenes desde el turno siguiente a su aparición.
- No hay límite de población en esta feature (se tratará en una spec posterior de casas/población).
- Casilla de aparición: la casilla libre transitable más cercana al punto de reunión de entre las casillas adyacentes al borde del centro urbano; empate: menor y, luego menor x. Si no hay ninguna libre, el aldeano espera en la cola hasta que se libere una (la producción queda bloqueada sin perder el progreso ni el coste).
- Punto de reunión: una casilla (o un recurso) fijado con clic derecho sobre el terreno o recurso estando seleccionado el centro urbano. Sin punto de reunión, el aldeano nuevo aparece y queda inactivo.
- Si el punto de reunión apunta a un recurso que se agota o desaparece antes de que salga el aldeano, el aldeano se comporta como si el recurso se hubiera agotado (va al recurso del mismo tipo más cercano; si no hay ninguno, queda inactivo).
- Si el punto de reunión es una casilla no transitable, se redirige a la casilla libre más cercana (misma regla que las órdenes de movimiento de la spec 001).
- El estado de cola y punto de reunión forma parte del estado de la partida (se guarda y restaura).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Encargar un aldeano (Priority: P1)

El jugador hace clic sobre su centro urbano y este queda seleccionado, mostrando un panel con la acción "Aldeano" y su coste en comida. Al pulsarla con comida suficiente, se descuenta el coste de las reservas y el aldeano entra en la cola de producción, visible en el panel con el tiempo que le queda.

**Why this priority**: Es el núcleo de la feature: convertir comida en más trabajadores. Sin ello no hay nada que producir.

**Independent Test**: Se selecciona el centro urbano, se pulsa "Aldeano" y se comprueba que la comida baja en el coste y que la cola muestra un elemento.

**Acceptance Scenarios**:

1. **Given** el centro urbano sin seleccionar, **When** el jugador hace clic sobre él, **Then** queda seleccionado, resaltado, y se muestra su panel con la acción "Aldeano" y su coste.
2. **Given** el centro urbano seleccionado y comida igual o superior al coste, **When** el jugador pulsa "Aldeano", **Then** la comida se reduce exactamente en el coste y el aldeano aparece en la cola con sus turnos restantes.
3. **Given** el centro urbano seleccionado y comida inferior al coste, **When** el jugador mira el panel, **Then** el botón "Aldeano" está desactivado y el coste sigue visible.
4. **Given** el botón desactivado, **When** la comida sube hasta alcanzar el coste (p. ej. tras depositar), **Then** el botón se activa.
5. **Given** una cola con 5 aldeanos (capacidad máxima), **When** el jugador mira el panel, **Then** el botón está desactivado e indica que la cola está llena.
6. **Given** varios aldeanos en cola, **When** el jugador cancela uno, **Then** desaparece de la cola y se le reembolsa su coste completo.

---

### User Story 2 - Aparición del aldeano al pasar turnos (Priority: P1)

Con aldeanos en la cola, cada vez que el jugador termina el turno la producción avanza. Cuando el aldeano al frente de la cola completa su tiempo, aparece en una casilla libre junto al centro urbano y la cola avanza al siguiente.

**Why this priority**: Sin la aparición, el coste pagado no produce nada; completa el ciclo mínimo jugable.

**Independent Test**: Con un aldeano en cola, se pasan los turnos de producción y se comprueba que aparece un aldeano nuevo adyacente al centro urbano en una casilla libre.

**Acceptance Scenarios**:

1. **Given** un aldeano en cola con 2 turnos restantes, **When** se resuelve un turno, **Then** le queda 1 turno y todavía no aparece.
2. **Given** un aldeano en cola con 1 turno restante, **When** se resuelve el turno, **Then** aparece un aldeano nuevo en una casilla libre adyacente al centro urbano y el siguiente de la cola empieza su cuenta.
3. **Given** que todas las casillas adyacentes al centro urbano están ocupadas, **When** termina el tiempo de un aldeano, **Then** no aparece, la producción espera sin perder progreso, y aparece en cuanto se libera una casilla.
4. **Given** el aldeano recién aparecido, **When** el jugador lo selecciona, **Then** puede darle órdenes igual que a los iniciales.
5. **Given** varios aldeanos en cola, **When** pasan los turnos, **Then** aparecen de uno en uno, en el orden en que se encargaron.

---

### User Story 3 - Punto de reunión (Priority: P2)

Con el centro urbano seleccionado, el jugador hace clic derecho en una casilla del mapa para fijar un punto de reunión, que se muestra con un marcador. Los aldeanos nuevos, al aparecer, se dirigen allí; si el punto está sobre un recurso, empiezan a recolectarlo directamente.

**Why this priority**: Evita tener que ordenar a mano cada aldeano nuevo y cumple el objetivo de "más gente recolectando"; la historia 1 y 2 ya son jugables sin ella.

**Independent Test**: Se fija el punto de reunión sobre un árbol, se produce un aldeano y se comprueba que, tras aparecer, recolecta madera sin órdenes adicionales.

**Acceptance Scenarios**:

1. **Given** el centro urbano seleccionado, **When** el jugador hace clic derecho sobre una casilla transitable, **Then** se fija el punto de reunión y se muestra un marcador visible mientras el centro urbano esté seleccionado.
2. **Given** un punto de reunión en una casilla transitable, **When** aparece un aldeano, **Then** recibe una orden de moverse a esa casilla y avanza hacia ella en los turnos siguientes.
3. **Given** un punto de reunión sobre un recurso, **When** aparece un aldeano, **Then** recibe la orden de recolectar ese recurso.
4. **Given** un punto de reunión sobre un recurso que se agota antes de que salga el aldeano, **When** aparece el aldeano, **Then** va al recurso del mismo tipo más cercano o, si no hay, queda inactivo.
5. **Given** un punto de reunión fijado, **When** el jugador hace clic derecho en otro lugar con el centro urbano seleccionado, **Then** el punto se actualiza y solo afecta a los aldeanos que aparezcan a partir de entonces.
6. **Given** un punto de reunión sobre una casilla no transitable, **When** se fija, **Then** se redirige a la casilla libre más cercana (empate: menor y, luego menor x).

---

### Edge Cases

- Comida exactamente igual al coste: se puede encargar y la comida queda a 0.
- Dos encargos seguidos con comida para solo uno: el primero se acepta; el segundo queda desactivado hasta que haya comida.
- Los aldeanos depositan comida en el mismo turno en que se resuelve la producción: el botón refleja las reservas actualizadas al inicio del turno siguiente.
- El jugador cancela el aldeano que está produciéndose (frente de la cola): se reembolsa todo el coste y el siguiente empieza su cuenta desde cero.
- Un aldeano aparece en el mismo turno en que otro aldeano se desplaza a la casilla elegida: la casilla de aparición se decide con el estado al final del movimiento de ese turno, sin superposición (FR-014 de la spec 001).
- Varios aldeanos aparecen con el mismo punto de reunión: ocupan casillas distintas al llegar, igual que en una orden de movimiento múltiple.
- Se pulsa "Terminar turno" con la cola vacía: no ocurre nada especial, el turno avanza.
- Se intenta encargar o cancelar durante la resolución del turno: se ignora (misma regla que otras órdenes).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: El jugador MUST poder seleccionar su centro urbano con un clic y deseleccionarlo; al seleccionarlo se muestra un panel con las acciones disponibles.
- **FR-002**: El panel del centro urbano MUST ofrecer la acción "Aldeano" mostrando siempre su coste en comida.
- **FR-003**: Al encargar un aldeano con comida suficiente, el juego MUST descontar el coste de las reservas en ese momento y añadirlo al final de la cola.
- **FR-004**: Sin comida suficiente, o con la cola llena, el botón "Aldeano" MUST estar desactivado sin ocultar el coste; el juego MUST rechazar cualquier encargo que se intente igualmente.
- **FR-005**: La cola MUST mostrar cada aldeano encargado y los turnos que le quedan para salir, y MUST permitir cancelar cualquiera, reembolsando su coste completo.
- **FR-006**: Cada resolución de turno MUST avanzar en 1 el progreso del aldeano al frente de la cola; al completar el tiempo de producción, el aldeano MUST aparecer y la cola avanzar.
- **FR-007**: El aldeano nuevo MUST aparecer en una casilla libre y transitable adyacente al centro urbano, elegida de forma determinista (la más cercana al punto de reunión o, sin él, la de menor y, luego menor x).
- **FR-008**: Si no hay ninguna casilla libre adyacente, la producción MUST esperar sin perder progreso ni coste hasta que se libere una.
- **FR-009**: El jugador MUST poder fijar un punto de reunión con clic derecho sobre una casilla o recurso con el centro urbano seleccionado, y MUST verlo marcado mientras el centro urbano esté seleccionado.
- **FR-010**: Un aldeano nuevo MUST recibir automáticamente la orden de moverse al punto de reunión o, si este es un recurso, la de recolectarlo.
- **FR-011**: El coste, el tiempo de producción y la capacidad de la cola MUST definirse como datos configurables, no en código.
- **FR-012**: Cola, progreso y punto de reunión MUST formar parte del estado de la partida y ser serializables.
- **FR-013**: La producción MUST resolverse de forma determinista a partir del estado y la semilla, y respetar el orden de resolución de la spec 001 (los aldeanos nacidos pueden recibir órdenes desde el turno siguiente).
- **FR-014**: Dos unidades MUST NOT ocupar la misma casilla al terminar la resolución de un turno, incluidos los aldeanos que aparecen.

### Key Entities

- **Cola de producción**: lista ordenada de encargos del centro urbano, con capacidad máxima; cada encargo guarda el tipo de unidad, el coste pagado y los turnos restantes.
- **Encargo**: tipo de unidad (aldeano), coste pagado y progreso.
- **Punto de reunión**: casilla o nodo de recurso objetivo del centro urbano; opcional.
- **Definición de unidad producible**: coste (recursos), tiempo de producción en turnos, edificio productor; datos configurables.
- **Centro urbano**: añade cola de producción y punto de reunión a lo que ya tenía (casillas, depósito).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Un jugador puede encargar su primer aldeano en menos de 10 segundos desde que empieza la partida, sin instrucciones.
- **SC-002**: El 100% de los encargos descuentan exactamente el coste y el 100% de las cancelaciones reembolsan exactamente el coste pagado (las reservas cuadran en cualquier secuencia de encargos y cancelaciones).
- **SC-003**: Un aldeano encargado con tiempo de producción T aparece exactamente tras T resoluciones de turno en el 100% de los casos (sin cola previa y con casilla libre).
- **SC-004**: Con el punto de reunión sobre un recurso, el 100% de los aldeanos nuevos empieza a recolectar sin que el jugador les dé ninguna orden.
- **SC-005**: Repetir la misma partida con la misma semilla y las mismas órdenes (incluidos encargos) produce el mismo estado al final de cada turno en el 100% de los casos.
- **SC-006**: Resolver un turno con una cola llena y todos los aldeanos activos sigue tardando menos de 2 segundos.

## Assumptions

- Depende de la spec 001 (mapa, recursos, aldeanos, órdenes persistentes, resolución determinista); no cambia sus reglas.
- Solo se produce el aldeano en el centro urbano; otras unidades, edificios productores y la población máxima quedan para specs posteriores.
- Solo cuesta comida; la estructura de coste admite otros recursos más adelante porque es un dato.
- Un único jugador humano, sin IA ni enemigos.
- Los valores por defecto (50 de comida, 2 turnos, cola de 5) se ajustarán al equilibrar.
- El arte del panel, la cola y el marcador del punto de reunión es provisional y cumple el principio de originalidad.
- Control con ratón y teclado; el soporte táctil queda fuera.
