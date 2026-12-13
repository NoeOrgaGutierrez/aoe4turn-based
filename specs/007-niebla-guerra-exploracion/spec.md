# Feature Specification: Niebla de guerra y exploración

**Feature Branch**: `feature/007-niebla-guerra-exploracion`

**Created**: 2026-12-13

**Status**: Draft

**Input**: User description: "Issue #23 — 007 Niebla de guerra y exploración. Como jugador quiero empezar viendo solo lo que rodea a mi gente y descubrir el mapa explorando. Casillas nunca vistas en negro; vistas pero sin visión actual, oscurecidas. Cada unidad y edificio tiene un radio de visión. Empiezo con una unidad exploradora rápida (más movimiento por turno, no recolecta). Hoja de ruta: versión 0.3 Presentación, orden 007."

## Clarifications

### Session 2026-12-13

**Resueltas por defecto (valores razonables, ajustables como datos; a confirmar por Noe en `/speckit-clarify`):**

- Hay tres estados de casilla para el jugador: **nunca vista** (negro), **vista antes pero sin visión actual** (oscurecida, "explorada") y **visible ahora** (normal).
- La visión se calcula en **radio circular en casillas** alrededor de cada unidad y edificio propios, sin bloqueo por terreno ni recursos (sin línea de visión). Es un dato por tipo de unidad y de edificio.
- Valores provisionales (datos): aldeano 4, explorador 8, centro urbano 8, casas y resto de edificios 3, obras en construcción 2. Ajustables sin tocar código.
- La visión se recalcula **al final de cada turno**, con las posiciones ya resueltas. Una casilla que entra en visión pasa a "explorada" para siempre (la exploración nunca se pierde).
- Las casillas **exploradas pero no visibles** muestran el terreno, los recursos y los edificios **tal como se vieron la última vez** (memoria), pero **no muestran unidades ni cambios posteriores** (recursos que se agotan, obras que avanzan). Al volver a verse se actualizan.
- Al empezar la partida el jugador ve solo el entorno de su centro urbano y de sus aldeanos iniciales; el resto del mapa está en negro.
- **Explorador**: unidad nueva, definida como datos (principio IV). Mueve más casillas por turno que el aldeano (provisional 8 frente a 4), **no recolecta, no construye** y no deposita. Empieza la partida con **uno**. Es de coste propio y **no se produce** en esta feature (no se añade edificio ni cola para entrenarlo); solo existe el inicial. Cuenta como población.
- No se pueden dar órdenes a casillas **nunca vistas** salvo **moverse** hacia ellas (hay que poder explorar). Construir exige que toda la huella sea visible o explorada. Recolectar o trabajar exige un objetivo ya conocido (visto).
- Los recursos y edificios en casillas nunca vistas **no se muestran**, ni en el mapa ni en el HUD; la generación del mapa no cambia.
- Sin combate ni enemigos en esta versión: la niebla oculta solo terreno, recursos y edificios propios no vistos; la ocultación de unidades enemigas queda preparada como regla pero sin enemigos que probar (fuera de alcance).
- La niebla es **solo del jugador humano**; la IA y otros jugadores no se añaden en esta feature.
- El estado de exploración forma parte del estado de la partida (se guarda y restaura) y la resolución sigue siendo determinista (principio II).
- Arte: la niebla (negro y oscurecido, bordes suaves) y el explorador (quieto y andando, mismo estilo pixel art que el aldeano) los dibuja la IA de los runners, como en 006; el explorador se pide como historia propia y pequeña.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Empiezo viendo solo lo que rodea a mi gente (Priority: P1)

Al empezar la partida el mapa está en negro salvo el entorno de mi centro urbano y mis unidades. Veo el terreno, los recursos y los edificios de esa zona, y nada más.

**Why this priority**: Es el núcleo del issue y cambia cómo se juega desde el primer turno.

**Independent Test**: Crear una partida y comprobar que solo las casillas dentro del radio de visión de las unidades y edificios iniciales son visibles y el resto es "nunca vista".

**Acceptance Scenarios**:

1. **Given** una partida recién creada, **When** se muestra el mapa, **Then** solo las casillas dentro del radio de visión de las unidades y edificios iniciales son visibles y las demás están en negro.
2. **Given** un recurso fuera de toda visión, **When** se muestra el mapa o el HUD, **Then** no aparece (ni su cantidad ni su icono).
3. **Given** el mismo mapa y semilla, **When** se crean dos partidas, **Then** las casillas visibles iniciales son idénticas.
4. **Given** una unidad cuyo radio de visión se solapa con el de otra, **When** se calcula la visión, **Then** una casilla es visible si cae en el radio de al menos una.

---

### User Story 2 - Explorar descubre el mapa y deja memoria (Priority: P1)

Cuando mis unidades se mueven, las casillas que entran en su visión se descubren. Si luego se alejan, esas casillas no vuelven al negro: quedan oscurecidas, mostrando lo que había la última vez que las vi.

**Why this priority**: Es el segundo criterio de aceptación y da sentido al resto: descubrir y recordar.

**Independent Test**: Mover una unidad a una zona nueva, comprobar que sus casillas pasan a visibles; moverla de vuelta y comprobar que pasan a "exploradas" y no a "nunca vistas".

**Acceptance Scenarios**:

1. **Given** una casilla nunca vista, **When** al final del turno cae en el radio de visión de una unidad, **Then** pasa a visible y queda marcada como explorada para siempre.
2. **Given** una casilla visible, **When** ninguna unidad ni edificio la cubre al final del turno, **Then** pasa a "explorada, sin visión actual" y se muestra oscurecida, nunca en negro.
3. **Given** un recurso en una casilla explorada sin visión actual, **When** otro jugador o un aldeano lo agota fuera de mi visión, **Then** el mapa sigue mostrando lo último que vi hasta que la casilla vuelva a ser visible.
4. **Given** una obra que avanza fuera de mi visión, **When** vuelvo a ver la casilla, **Then** se actualiza a su estado real.
5. **Given** casillas exploradas oscurecidas, **When** se muestra el mapa, **Then** se distinguen visualmente de las visibles y de las nunca vistas.

---

### User Story 3 - Un explorador rápido para descubrir el mapa (Priority: P1)

Empiezo con una unidad exploradora que se mueve más casillas por turno que un aldeano, ve más lejos que él y no puede recolectar ni construir. La envío a recorrer el mapa para descubrirlo.

**Why this priority**: Es el tercer criterio de aceptación y la herramienta principal de exploración.

**Independent Test**: Crear una partida, comprobar que hay un explorador, ordenar un movimiento largo y comprobar que avanza más casillas por turno que un aldeano; ordenar recolectar o construir y comprobar que se rechaza.

**Acceptance Scenarios**:

1. **Given** una partida recién creada, **When** se listan las unidades, **Then** hay exactamente un explorador propio además de los aldeanos iniciales.
2. **Given** el explorador y un aldeano con la misma ruta larga, **When** pasan los mismos turnos, **Then** el explorador recorre más casillas por turno (según los datos).
3. **Given** el explorador seleccionado, **When** el jugador ordena recolectar, construir, trabajar una granja o depositar, **Then** la orden se rechaza con un motivo y no cambia el estado; el HUD no ofrece esas acciones.
4. **Given** el explorador moviéndose, **When** termina el turno, **Then** descubre las casillas de su radio de visión a lo largo de su recorrido final (posición al final del turno).
5. **Given** el explorador seleccionado, **When** se mira el HUD, **Then** se ve como una unidad distinta del aldeano y solo ofrece el movimiento.

---

### User Story 4 - Las órdenes respetan lo que sé del mapa (Priority: P2)

No puedo construir ni recolectar sobre lo que no he visto, pero sí puedo enviar a mis unidades a explorar zonas desconocidas.

**Why this priority**: Evita trampas (construir a ciegas, recolectar recursos no descubiertos) sin impedir explorar; depende de las historias anteriores.

**Independent Test**: Intentar construir sobre casillas nunca vistas (rechazo) y ordenar un movimiento a una casilla nunca vista (aceptado).

**Acceptance Scenarios**:

1. **Given** una zona con alguna casilla nunca vista, **When** el jugador intenta colocar una construcción, **Then** se rechaza sin gastar recursos y se indica el motivo.
2. **Given** una casilla nunca vista, **When** el jugador ordena a una unidad moverse hasta ella, **Then** la orden se acepta (la ruta se calcula sobre el mapa real).
3. **Given** un recurso nunca visto, **When** se ordena recolectarlo, **Then** la orden no se puede dar: el jugador no puede seleccionarlo y cualquier orden directa se rechaza.
4. **Given** un recurso explorado, sin visión actual, **When** se ordena recolectarlo, **Then** se acepta; al llegar, si ya no existe, se aplican las reglas de recurso agotado de la spec 004.

---

### User Story 5 - Niebla y explorador con buena apariencia (Priority: P3)

El negro y el oscurecimiento se ven bien: bordes suaves entre casillas, sin cuadrículas duras, y el explorador tiene un arte propio y legible, quieto y andando.

**Why this priority**: Es presentación; las reglas funcionan sin ella (con tonos planos), pero la versión 0.3 es de presentación. Se pide como arte aparte (`area:arte`).

**Independent Test**: Captura del mapa con las tres clases de casilla: se distinguen y los bordes de la niebla no parecen rombos aislados.

**Acceptance Scenarios**:

1. **Given** una zona descubierta junto a otra sin descubrir, **When** se muestra, **Then** la frontera es suave (no un borde duro de rombos).
2. **Given** una casilla que pasa de visible a explorada, **When** se muestra, **Then** el cambio es claro y no parpadea.
3. **Given** el explorador quieto y andando, **When** se muestra, **Then** tiene arte propio, coherente con el aldeano, con el color de equipo visible.

---

### Edge Cases

- Unidad en el borde del mapa: el radio se recorta al mapa, sin errores.
- Una unidad desaparece o una obra se cancela: la visión que daba se recalcula; lo ya explorado se mantiene.
- Una obra de edificio recién ordenada aporta su visión de obra (menor) y, al terminar, la del edificio terminado.
- Partida cargada: se restauran las casillas exploradas y la memoria de lo visto; las visibles se recalculan al cargar.
- Explorador sin objetivo: se queda quieto, sin consumir turnos de producción ni población extra más allá de la suya.
- Ruta por casillas nunca vistas: el movimiento funciona sobre el mapa real y no revela casillas por el camino; solo se descubre lo que queda dentro del radio de visión **al final del turno**.
- Recurso en una casilla explorada que se agota fuera de la vista: el jugador solo se entera al volver a verlo o al llegar un aldeano.
- Casilla visible por varias unidades a la vez: solo cuenta una vez; no hay efectos acumulados.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Cada casilla del mapa MUST tener, para el jugador, uno de tres estados: nunca vista, explorada sin visión actual o visible. El estado MUST formar parte del estado de la partida.
- **FR-002**: Cada unidad y cada edificio (incluidas las obras) MUST tener un radio de visión definido como dato; ajustarlo NO DEBE requerir cambiar código.
- **FR-003**: Al final de cada turno, las casillas dentro del radio de visión de cualquier unidad o edificio propio MUST pasar a visibles y quedar marcadas como exploradas; las demás MUST pasar a explorada (si ya lo estaban) o seguir nunca vistas.
- **FR-004**: Una casilla explorada MUST NOT volver a nunca vista. La visión MUST ser circular en casillas, sin bloqueo por terreno ni recursos, y recortada a los límites del mapa.
- **FR-005**: Al empezar la partida solo MUST ser visibles las casillas dentro del radio de visión de las unidades y edificios iniciales.
- **FR-006**: El mapa MUST mostrar las casillas nunca vistas en negro y las exploradas sin visión actual oscurecidas; los recursos y edificios en casillas nunca vistas MUST NOT mostrarse, ni en el mapa ni en el HUD.
- **FR-007**: Una casilla explorada sin visión actual MUST mostrar el terreno, los recursos y los edificios tal como se vieron la última vez y MUST NOT mostrar sus cambios posteriores ni unidades; al volver a ser visible MUST actualizarse.
- **FR-008**: El juego MUST incluir una unidad nueva, el explorador, definida como datos, con más movimiento por turno que el aldeano, mayor radio de visión que él, sin capacidad de recolectar, construir, trabajar en granjas ni depositar.
- **FR-009**: La partida MUST empezar con un explorador propio, además de los aldeanos iniciales; no hay forma de producir más en esta feature.
- **FR-010**: Las órdenes de recolectar, construir, trabajar y depositar dadas al explorador MUST rechazarse con un motivo, sin cambiar el estado; el HUD MUST no ofrecer esas acciones para él.
- **FR-011**: Una construcción MUST rechazarse, sin gastar recursos, si alguna casilla de su huella es nunca vista. Recolectar y trabajar MUST exigir un objetivo que el jugador haya visto al menos una vez.
- **FR-012**: Mover una unidad a una casilla nunca vista MUST aceptarse. El pathfinding MUST usar el mapa real sin revelar casillas por el camino.
- **FR-013**: Las casillas exploradas, la memoria de lo visto y las visibles MUST ser serializables y restaurables; la resolución MUST ser determinista a partir del estado y la semilla.
- **FR-014**: La niebla MUST ser solo del jugador humano; esta feature no añade jugadores ni IA.
- **FR-015**: El comportamiento existente (recolección, construcción, producción, granjas, depósitos) MUST seguir funcionando igual sobre zonas visibles o exploradas.
- **FR-016**: La niebla y el explorador MUST tener arte propio, en el estilo de la spec 014/006, con frontera suave entre casillas y color de equipo visible en el explorador; el explorador se dibuja como historia aparte (quieto y andando).

### Key Entities

- **Estado de visión**: para cada casilla, nunca vista, explorada o visible; parte del estado de la partida.
- **Radio de visión**: dato por tipo de unidad y de edificio (y de obra), en casillas.
- **Memoria del mapa**: lo último que el jugador vio de cada casilla explorada (terreno, recurso y su etapa visual, edificio y su fase).
- **Explorador**: unidad definida como datos; movimiento alto, visión amplia, sin capacidades económicas.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Al empezar la partida, el 100% de las casillas fuera del radio de visión de las unidades y edificios iniciales se muestran en negro y el 100% de las de dentro se muestran visibles.
- **SC-002**: Tras mover una unidad a una zona nueva, el 100% de las casillas de su radio al final del turno pasan a visibles y ninguna casilla explorada vuelve a nunca vista en ninguna secuencia de movimientos.
- **SC-003**: El explorador recorre al menos el doble de casillas por turno que un aldeano y el 100% de las órdenes económicas dadas al explorador se rechaza.
- **SC-004**: El 100% de las construcciones sobre casillas nunca vistas se rechaza sin gastar recursos y el 100% de los movimientos a casillas nunca vistas se acepta.
- **SC-005**: Tras guardar y cargar, el 100% de las casillas exploradas y su memoria coinciden con las anteriores.
- **SC-006**: Repetir una partida con la misma semilla y las mismas órdenes produce los mismos estados de visión al final de cada turno en el 100% de los casos.
- **SC-007**: Un jugador nuevo distingue a primera vista una casilla nunca vista, una explorada y una visible, y descubre un tercio del mapa con el explorador en menos de 15 turnos.
- **SC-008**: Resolver un turno con niebla en un mapa de 64×64 y todas las unidades sigue tardando menos de 2 segundos.

## Assumptions

- Se parte de las specs 001 a 006: escenario, producción, casas, campamentos, granjas y apartado gráfico, que se reutilizan sin cambios de reglas.
- Solo existe el jugador humano y no hay enemigos ni combate; la ocultación de unidades enemigas queda como regla para specs posteriores (008 en adelante).
- No hay línea de visión ni altura de terreno; la visión es circular y uniforme.
- Los valores (radios 4/8/8/3/2, movimiento del explorador 8) son provisionales y se ajustan como datos sin tocar código.
- El nombre "explorador" y su arte son propios (principio I); no se añade producción de exploradores ni tecnologías de visión.
- Las casillas se oscurecen en visión normal sin transparencia dependiente de la hora o el clima; no hay ciclo día/noche.
- El minimapa, si existiera, usará los mismos estados; no se añade uno nuevo en esta feature.
