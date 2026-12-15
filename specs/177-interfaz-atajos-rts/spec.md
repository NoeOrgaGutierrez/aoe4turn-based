# Feature Specification: Interfaz y atajos de teclado estilo RTS clásico (QoL)

**Feature Branch**: `feature/issue-177-spec-20261215-1150`

**Created**: 2026-12-15

**Status**: Draft

**Input**: User description: "Issue #177 — Mejoras de interfaz y atajos de teclado estilo RTS clásico (QoL). Como jugador que conoce los RTS clásicos quiero que la interfaz tenga la misma organización y comodidad de uso (HUD, panel de selección, panel de órdenes, minimapa, cola de producción, atajos de teclado) para jugar con las costumbres que ya tengo y dar órdenes más rápido."

## Clarifications

### Session 2026-12-15

**Resueltas por defecto (propuestas del issue; Noe puede ajustarlas en `/speckit-clarify`):**

- **Atajos fijos**: no hay remapeo por el jugador en esta feature (queda como feature futura).
- **Grupos de control**: son estado de interfaz; **no** se guardan con la partida.
- **Disposición**: recursos y población arriba; minimapa abajo a la derecha; panel de selección en el centro inferior; panel de órdenes (cuadrícula) abajo a la izquierda.
- **Atajos por defecto** (ajustados al teclado en español): letras por orden de la cuadrícula de órdenes; `Ctrl+1..9` asigna grupo; `1..9` selecciona grupo; `.` siguiente aldeano inactivo; `H` centro urbano; `Enter` o `Espacio` fin de turno; `Esc` cancelar; `F1` ayuda.
- **Selección múltiple con ratón**: doble clic sobre una unidad selecciona todas las del mismo tipo; `Shift`+clic añade o quita unidades de la selección, y el panel inferior muestra cuáles están seleccionadas.
- **Teclas reservadas del navegador** (`Ctrl+W`, `F5`, etc.) no se usan, para que la versión web funcione igual.
- **Originalidad (principio I)**: solo se copian la organización y los atajos (convenciones del género); nombres, textos, iconos, arte, fuentes y audio son propios.
- **No cambia ninguna regla de juego**: economía, combate, IA, balance y simulación quedan intactos.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Atajos de teclado básicos y ayuda de atajos (Priority: P1)

Como jugador quiero dar órdenes, terminar el turno, cancelar y mover la cámara con el teclado, y consultar la lista completa de atajos cuando lo necesite.

**Why this priority**: es la base de las demás historias y aporta valor por sí sola (dar órdenes más rápido).

**Independent Test**: en una partida, pulsar el atajo de una orden y comprobar que ocurre lo mismo que al hacer clic en su botón; abrir la ayuda con `F1` y comprobar que lista todos los atajos vigentes.

**Acceptance Scenarios**:

1. **Given** una unidad o edificio seleccionado con órdenes disponibles, **When** pulso el atajo de una orden, **Then** se ejecuta igual que si hiciera clic en su botón.
2. **Given** una partida en curso, **When** pulso el atajo de fin de turno, **Then** se comporta igual que el botón actual de fin de turno.
3. **Given** una colocación o una orden en curso, **When** pulso `Esc`, **Then** se cancela.
4. **Given** la partida en curso, **When** pulso una tecla de cámara (desplazar, centrar en la selección, ir a la última alerta), **Then** la cámara se mueve con suavidad y no sale de los límites del mapa.
5. **Given** la partida en curso, **When** pulso `F1`, **Then** veo la lista completa de atajos vigentes, y puedo cerrarla.

---

### User Story 2 - Selección rápida y grupos de control (Priority: P2)

Como jugador con varias unidades quiero seleccionarlas y localizarlas rápido con grupos de control y atajos de selección.

**Why this priority**: acelera el manejo de muchas unidades; depende de la historia 1.

**Independent Test**: asignar un grupo con `Ctrl+número`, deseleccionar, pulsar el número y comprobar que se recupera; pulsarlo dos veces seguidas y comprobar que la cámara se centra.

**Acceptance Scenarios**:

1. **Given** unidades seleccionadas, **When** pulso `Ctrl+número`, **Then** quedan asignadas a ese grupo.
2. **Given** un grupo asignado, **When** pulso su número, **Then** se selecciona ese grupo; **When** lo pulso dos veces seguidas, **Then** la cámara se centra en él.
3. **Given** una unidad, **When** hago doble clic sobre ella (o uso el atajo), **Then** se seleccionan todas las unidades de ese mismo tipo.
4. **Given** varias unidades seleccionadas, **When** hago `Shift`+clic sobre una de ellas, **Then** se quita de la selección (y con `Shift`+clic en otra, se añade), y el panel inferior refleja cuáles están seleccionadas.
5. **Given** aldeanos sin tarea, **When** pulso el atajo de aldeano inactivo, **Then** se selecciona el siguiente aldeano inactivo y la cámara va a él; pulsarlo de nuevo pasa al siguiente.
6. **Given** un centro urbano propio, **When** pulso `H`, **Then** se selecciona y la cámara va a él.
7. **Given** una unidad de un grupo que ha muerto, **When** pulso el número del grupo, **Then** se selecciona solo lo que sigue vivo; si el grupo queda vacío no ocurre nada.

---

### User Story 3 - Rediseño del HUD (Priority: P3)

Como jugador quiero un HUD organizado como los RTS de referencia: barra superior de recursos y población, panel de selección y panel de órdenes en cuadrícula con atajos visibles y descripciones.

**Why this priority**: es el cambio visual central; depende de la historia 1 para mostrar atajos.

**Independent Test**: arrancar una partida y comprobar la disposición; seleccionar una unidad y un edificio y comprobar nombre, retrato, estadísticas y órdenes.

**Acceptance Scenarios**:

1. **Given** una partida en pantalla, **When** la miro, **Then** los recursos y la población están arriba, el minimapa abajo a la derecha, el panel de selección en el centro inferior y el panel de órdenes abajo a la izquierda.
2. **Given** una unidad o edificio seleccionado, **When** miro el panel inferior, **Then** veo su nombre, retrato/icono, estadísticas y sus órdenes como botones con el atajo visible.
3. **Given** un botón de orden, **When** paso el ratón por encima, **Then** veo una descripción con coste y atajo.
4. **Given** una unidad o edificio nuevo definido en los datos, **When** lo selecciono, **Then** sus órdenes y atajos aparecen sin cambios en el código del panel.

---

### User Story 4 - Cola de producción visible y cancelable (Priority: P4)

Como jugador quiero ver la cola de producción de un edificio con iconos y progreso, y cancelar elementos con un clic.

**Why this priority**: mejora el control de la producción; depende de la historia 3.

**Independent Test**: encolar varias unidades en un edificio, ver la cola y cancelar una con clic.

**Acceptance Scenarios**:

1. **Given** un edificio que produce con elementos en cola, **When** miro su panel, **Then** veo cada elemento con su icono y el progreso del actual.
2. **Given** la cola visible, **When** hago clic en un elemento, **Then** se cancela (con la misma devolución de coste que la regla actual de cancelación) y desaparece de la cola.

---

### User Story 5 - Minimapa (Priority: P5)

Como jugador quiero un minimapa para ver el mapa entero y moverme rápido por él.

**Why this priority**: da orientación y navegación rápida; depende de la historia 3.

**Independent Test**: hacer clic y arrastrar sobre el minimapa y comprobar que la cámara sigue el punto.

**Acceptance Scenarios**:

1. **Given** el minimapa, **When** hago clic o arrastro sobre él, **Then** la cámara se centra en ese punto.
2. **Given** el minimapa, **When** lo miro, **Then** veo terreno, edificios, unidades por color de jugador y el rectángulo de la vista actual.
3. **Given** zonas inexploradas o fuera de visión, **When** miro el minimapa, **Then** respeta la niebla de guerra igual que el mapa principal (no revela unidades enemigas ocultas).

---

### User Story 6 - Arte de la interfaz (Priority: P6)

Como jugador quiero que marcos, iconos de órdenes y recursos, retratos y cursor tengan un aspecto propio y coherente con el resto del juego.

**Why this priority**: es visual y puede hacerse en paralelo a la historia 3 con marcadores provisionales; se integra después.

**Independent Test**: ver el HUD con los marcos e iconos propios, en el mismo estilo isométrico que `assets/art/`.

**Acceptance Scenarios**:

1. **Given** el HUD, **When** lo miro, **Then** marcos de panel, iconos de órdenes y de recursos, retratos y cursor son propios y encajan con el estilo de `specs/006-apartado-grafico`.
2. **Given** el arte entregado, **When** se revisa, **Then** no reproduce nombres, iconos ni arte de ningún juego comercial y todo recurso externo consta en `CREDITS.md`.

---

### Edge Cases

- Pulsar un atajo de orden sin selección, o cuya orden no está disponible (sin recursos, edificio en obra): no ocurre nada y se avisa como hoy lo haría el botón deshabilitado.
- Dos órdenes de unidades distintas con la misma letra: en una selección mixta el atajo se resuelve contra el panel de órdenes visible, así que no hay ambigüedad.
- Grupo de control asignado a unidades que luego mueren o se pierden por niebla: solo se selecciona lo que sigue siendo propio y vivo.
- Doble pulsación del número: se distingue de dos pulsaciones separadas por un intervalo corto fijo.
- Aldeano inactivo cuando no hay ninguno: no ocurre nada; al llegar al último vuelve al primero.
- Minimapa con niebla: no revela edificios o unidades enemigas no visibles.
- Teclas con foco en un cuadro de texto o menú abierto: no disparan atajos de partida.
- Ventana pequeña o resolución distinta: los paneles siguen visibles sin solaparse con el minimapa.
- Las combinaciones reservadas del navegador no se usan.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: El juego MUST tener un atajo de teclado fijo para cada orden de la cuadrícula de órdenes, fin de turno, cancelar, cámara, selección rápida y ayuda; ejecutarlo equivale a hacer clic en el botón correspondiente.
- **FR-002**: El juego MUST ofrecer una pantalla de ayuda (`F1`) con la lista completa de atajos vigentes, generada a partir de los mismos datos que usan los atajos.
- **FR-003**: Los atajos y botones de cada unidad y edificio MUST salir de los datos de contenido, no de código por tipo; una unidad o edificio nuevo aparece con sus órdenes sin cambiar el código del panel.
- **FR-004**: El jugador MUST poder asignar grupos de control con `Ctrl+1..9`, seleccionarlos con `1..9` y centrar la cámara con doble pulsación.
- **FR-005**: El jugador MUST poder seleccionar todas las unidades del mismo tipo (doble clic o atajo), añadir o quitar unidades con `Shift`+clic, y ver en el panel cuáles están seleccionadas.
- **FR-006**: El jugador MUST poder saltar al siguiente aldeano inactivo, al centro urbano y a la selección actual con atajos, con la cámara moviéndose con suavidad y dentro de los límites del mapa.
- **FR-007**: El HUD MUST organizarse con recursos y población arriba, minimapa abajo a la derecha, panel de selección centrado abajo y panel de órdenes en cuadrícula abajo a la izquierda.
- **FR-008**: El panel de selección MUST mostrar nombre, retrato/icono, estadísticas y órdenes con su atajo visible; con selección múltiple, la lista de unidades seleccionadas.
- **FR-009**: Cada botón de orden MUST mostrar al pasar el ratón una descripción con coste y atajo.
- **FR-010**: El panel de un edificio que produce MUST mostrar la cola de producción con iconos y progreso, y permitir cancelar un elemento con clic.
- **FR-011**: El minimapa MUST mostrar terreno, edificios, unidades por color de jugador y el rectángulo de la vista, respetar la niebla de guerra y mover la cámara con clic y arrastre.
- **FR-012**: La lógica de grupos de control, selección por tipo, selección con `Shift` y aldeano inactivo MUST vivir fuera de las escenas, sin depender de nodos, y tener tests automáticos headless (principios II y III).
- **FR-013**: Marcos, iconos, retratos y cursor MUST ser arte propio dibujado con `art/codigo/` según `docs/ART.md`, sin recursos de otros juegos (principio I).
- **FR-014**: Ningún atajo MUST usar combinaciones reservadas por el navegador, para que la exportación web funcione igual.
- **FR-015**: Ningún cambio de esta feature MUST alterar las reglas de la simulación; los tests existentes siguen pasando.

### Key Entities *(include if feature involves data)*

- **Orden con atajo**: acción disponible para una selección, con nombre, descripción, coste, icono y tecla; definida en los datos de la unidad o edificio.
- **Grupo de control**: número 1–9 asociado a un conjunto de unidades propias; estado de interfaz, no se guarda con la partida.
- **Selección**: conjunto de unidades o un edificio seleccionados, con la posibilidad de añadir y quitar elementos.
- **Elemento de cola de producción**: unidad en producción o en espera en un edificio, con icono, progreso y coste devolvible al cancelar.
- **Mapa de atajos**: tabla de teclas fijas a acciones, origen de la ayuda de atajos.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: El 100 % de las órdenes disponibles de las unidades y edificios existentes se pueden dar con teclado, y cada una muestra su atajo en el panel.
- **SC-002**: Un jugador acostumbrado a los RTS clásicos encuentra recursos, minimapa, selección y órdenes a la primera, sin instrucciones, y da una orden con atajo en menos de 2 segundos desde la selección.
- **SC-003**: Seleccionar un grupo de control y centrar la cámara en él requiere como máximo dos pulsaciones de tecla.
- **SC-004**: Mover la cámara a cualquier punto del mapa con el minimapa requiere un solo clic o arrastre.
- **SC-005**: La ayuda de atajos lista el 100 % de los atajos vigentes, sin entradas obsoletas ni faltantes.
- **SC-006**: El 100 % de los tests existentes de reglas sigue pasando y las reglas nuevas de interfaz (grupos, selección por tipo, `Shift`, inactivo) están cubiertas por tests headless.
- **SC-007**: Añadir una unidad o edificio nuevo en los datos muestra sus órdenes y atajos sin tocar código de interfaz.

## Assumptions

- La feature se entrega en 6 historias, cada una en su PR y fusionadas en orden (1 → 2 y 3 → 4 y 5; la 6 en paralelo a la 3 y se integra después).
- Remapeo de teclas, mandos, táctil, accesibilidad, chat, diplomacia y alertas de combate quedan fuera; "ir a la última alerta" usa solo los avisos que ya existan en el juego y no hace nada si no hay ninguno.
- La spec `006-apartado-grafico` define el estilo visual al que debe ajustarse el nuevo HUD.
- Código afectado previsible: HUD, panel de edificio, controlador de selección, controlador de cámara, escena principal y ajustes de usuario (se concreta en `plan.md`).
- Un solo jugador humano sobre teclado y ratón de escritorio; la versión web usa las mismas teclas.
