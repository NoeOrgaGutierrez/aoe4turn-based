# Feature Specification: Granjas

**Feature Branch**: `feature/005-granjas`

**Created**: 2026-12-12

**Status**: Draft

**Input**: User description: "Issue #21 — 005 Granjas. Como jugador quiero construir granjas para tener comida sin depender de las bayas. Una granja cuesta madera y ocupa varias casillas junto a un molino o centro urbano. Un aldeano asignado a la granja recolecta comida cada turno sin agotarla. Solo un aldeano por granja. Hoja de ruta: versión 0.2 Economía, orden 005."

## Clarifications

### Session 2026-12-12

**Resueltas por defecto (valores razonables, ajustables como datos; a confirmar por Noe en `/speckit-clarify`):**

- La granja es un edificio construible definido como datos, que se construye con las reglas de obra de la casa y los campamentos (specs 003 y 004): un aldeano ordena la obra, se paga el coste al ordenarla, el progreso avanza con "aldeano-turno", varios aldeanos la aceleran y se puede cancelar con reembolso.
- Huella de la granja: 3×3 casillas (dato del edificio; "varias casillas").
- Coste provisional: 60 de madera. Esfuerzo provisional: 3 aldeano-turno. Máximo de constructores: 1 (dato). Valores como datos, ajustables sin tocar código.
- Condición de colocación: la zona debe ser válida como en la casa (libre, transitable, sin recursos y dentro del mapa) y además **adyacente a la huella de un molino o centro urbano terminado del jugador** (adyacente incluye diagonales). Una obra de molino sin terminar no cuenta.
- La granja no suma población, no tiene salud y no puede ser atacada ni destruida en esta feature.
- Cada granja tiene un único puesto de trabajo. Un aldeano "asignado" es el que recibe la orden de trabajar en ella; ese aldeano se queda trabajando en la granja de forma indefinida hasta recibir otra orden.
- Recolección: el aldeano asignado produce comida cada turno con una tasa fija (valor provisional: 2 de comida por turno, dato ajustable), que se acumula como carga. La granja nunca se agota.
- Depósito: el aldeano deposita su carga de comida en el punto de depósito terminado más cercano que acepte comida (molino o centro urbano, spec 004). Por la regla de adyacencia, la granja queda junto a uno de ellos.
- Si el aldeano asignado está ocupado en otra tarea o no puede llegar, la granja simplemente no produce hasta que haya un aldeano trabajando en ella.
- Un aldeano puede trabajar solo en una granja a la vez. Si se ordena a otro aldeano trabajar en una granja ya ocupada, se rechaza la orden sin cambios.
- No se añaden mejoras tecnológicas, reposición de granjas ni otros tipos de granja.
- La granja y su ocupante forman parte del estado de la partida (se guarda y restaura).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Construir una granja junto a un molino o centro urbano (Priority: P1)

El jugador selecciona un aldeano y elige construir una granja en una zona libre de varias casillas pegada a un molino o al centro urbano. Si tiene madera suficiente, se descuenta el coste, el aldeano construye durante varios turnos y la granja queda terminada.

**Why this priority**: Sin poder construir granjas no hay fuente de comida alternativa a las bayas; es la base de la feature.

**Independent Test**: Con madera suficiente y un molino terminado, se ordena una granja adyacente, se pasan los turnos necesarios y se comprueba que la granja existe y está terminada.

**Acceptance Scenarios**:

1. **Given** un aldeano seleccionado, madera igual o superior al coste y una zona válida adyacente a un molino o centro urbano terminado, **When** el jugador ordena la granja, **Then** la madera baja exactamente en el coste y aparece la obra con barra de progreso.
2. **Given** madera inferior al coste, **When** el jugador mira las acciones de construcción, **Then** la granja aparece desactivada mostrando su coste.
3. **Given** una zona que no toca ningún molino ni centro urbano terminado, **When** el jugador intenta colocar la granja, **Then** se rechaza sin gastar madera y se indica el motivo.
4. **Given** una zona con alguna casilla ocupada, no transitable, con recurso o fuera del mapa, **When** el jugador intenta colocar la granja, **Then** se rechaza sin gastar madera y se indica el motivo.
5. **Given** una obra de granja a un turno de completarse, **When** se resuelve el turno, **Then** la granja queda terminada y los constructores quedan inactivos.
6. **Given** una obra de granja sin comenzar, **When** el jugador la cancela, **Then** se reembolsa la madera y las casillas quedan libres.

---

### User Story 2 - Un aldeano cultiva la granja sin agotarla (Priority: P1)

El jugador asigna un aldeano a una granja terminada. El aldeano produce comida cada turno, la lleva al molino o centro urbano más cercano y vuelve, indefinidamente, porque la granja no se agota.

**Why this priority**: Es el objetivo del issue: comida sostenida sin depender de las bayas.

**Independent Test**: Se asigna un aldeano a una granja y se resuelven muchos turnos; las reservas de comida suben de forma continua y la granja sigue disponible tras superar con creces la cantidad de comida de una baya.

**Acceptance Scenarios**:

1. **Given** una granja terminada sin ocupante, **When** el jugador asigna un aldeano a ella, **Then** el aldeano se dirige a la granja y empieza a trabajar en ella.
2. **Given** un aldeano trabajando en una granja, **When** se resuelve cada turno, **Then** acumula comida a la tasa de la granja.
3. **Given** un aldeano con la carga llena, **When** termina de acumularla, **Then** deposita en el molino o centro urbano más cercano, suma la comida a las reservas y regresa a la granja.
4. **Given** una granja trabajada durante muchos turnos (más comida que el total de una baya), **When** se comprueba el estado, **Then** la granja sigue activa, sin cantidad restante que se agote.
5. **Given** una granja sin aldeano asignado, **When** se resuelve el turno, **Then** no produce comida.

---

### User Story 3 - Solo un aldeano por granja (Priority: P1)

Una granja admite exactamente un trabajador. El jugador no puede poner un segundo aldeano a trabajar en la misma granja.

**Why this priority**: Es un criterio de aceptación explícito del issue y condiciona el equilibrio de la economía.

**Independent Test**: Con una granja ocupada, se ordena a un segundo aldeano trabajar en ella y se comprueba que se rechaza y que solo el primero produce.

**Acceptance Scenarios**:

1. **Given** una granja con un aldeano trabajando, **When** el jugador ordena a otro aldeano trabajar en ella, **Then** la orden se rechaza con un motivo y nada cambia.
2. **Given** dos órdenes en el mismo turno para trabajar en la misma granja libre, **When** se resuelve el turno, **Then** solo la primera según el orden de resolución se acepta y la otra se rechaza.
3. **Given** un aldeano que abandona la granja (recibe otra orden), **When** la granja queda libre, **Then** otro aldeano puede ser asignado a ella.
4. **Given** una granja ocupada, **When** se mira la interfaz, **Then** se distingue visualmente de una granja libre.

---

### Edge Cases

- Una granja terminada sin molino ni centro urbano cerca porque no hay ninguno accesible que acepte comida: el aldeano conserva la carga y reintenta (reglas de la spec 004); la adyacencia solo se exige al colocar.
- Dos aldeanos ordenan obras solapadas (granjas, casas o campamentos) en el mismo turno: se aplica el orden de resolución de la spec 001; el primero la obtiene y el segundo recibe rechazo sin gastar madera.
- El aldeano que trabaja en la granja recibe una orden distinta con carga parcial: conserva la carga según las reglas de la spec 004 y la granja queda libre.
- Se ordena trabajar en una obra de granja sin terminar: se rechaza; solo se trabaja en granjas terminadas.
- Varias granjas alrededor del mismo molino: cada una funciona de forma independiente, con su propio aldeano.
- Aldeano asignado a una granja y no puede llegar a ella (ruta bloqueada): se rechaza la orden con motivo.
- Granja sin bayas en el mapa: la economía de comida sigue siendo posible solo con granjas.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: El juego MUST ofrecer la granja como edificio construible, definido como datos (coste en madera, esfuerzo, huella, máximo de constructores, tasa de comida por turno y capacidad de trabajadores).
- **FR-002**: La granja MUST ocupar una huella de varias casillas (provisional 3×3) y MUST colocarse solo sobre una zona válida y adyacente a la huella de un molino o centro urbano terminado del jugador.
- **FR-003**: Los aldeanos MUST poder construir la granja con las mismas reglas de pago, progreso, cancelación y reembolso que la casa y los campamentos; la acción MUST mostrar su coste y estar desactivada sin madera suficiente.
- **FR-004**: Un aldeano asignado a una granja terminada MUST producir comida cada turno a la tasa definida en los datos y MUST depositarla en el punto de depósito terminado más cercano que acepte comida.
- **FR-005**: La granja MUST NOT agotarse: no existe cantidad restante y sigue produciendo mientras tenga un aldeano trabajando.
- **FR-006**: Una granja MUST admitir como máximo un aldeano trabajando; cualquier orden que supere ese límite MUST rechazarse con un motivo, sin cambiar el estado.
- **FR-007**: Una granja sin aldeano asignado MUST NOT producir comida. Una obra de granja sin terminar MUST NOT admitir trabajadores.
- **FR-008**: Una granja MUST ocupar su huella desde que se ordena la obra, quedando esas casillas como no disponibles para otras construcciones y para el movimiento de unidades, salvo para el aldeano que la cultiva (que puede situarse sobre ella o en su borde).
- **FR-009**: El HUD MUST permitir elegir la granja al construir, ordenar a un aldeano trabajar en una granja terminada, y diferenciar visualmente una granja en obra, libre y ocupada, con barra de progreso en la obra.
- **FR-010**: Las granjas, sus obras y su ocupante MUST formar parte del estado de la partida y ser serializables; la resolución MUST ser determinista a partir del estado y la semilla.
- **FR-011**: Ajustar el coste, la tasa o la huella de la granja NO DEBE requerir cambiar código, solo datos.
- **FR-012**: La recolección de bayas y los depósitos existentes MUST seguir funcionando igual cuando no haya granjas.

### Key Entities

- **Granja**: edificio construible definido por datos (coste en madera, esfuerzo, huella de varias casillas, tasa de comida por turno, un único puesto de trabajo); no se agota.
- **Obra de granja**: granja en construcción; posición, progreso, constructores y estado; no admite trabajadores.
- **Aldeano cultivador**: aldeano asignado a una granja que produce comida cada turno y la deposita en el punto más cercano que acepte comida.
- **Molino / centro urbano**: edificios terminados que condicionan dónde se puede colocar una granja y que suelen servir como depósito de su comida.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Un jugador con un molino o centro urbano y madera suficiente consigue una granja terminada y productiva en menos de 10 turnos desde que la ordena.
- **SC-002**: Una granja con un aldeano produce comida durante al menos 100 turnos seguidos sin interrupciones ni agotarse (el 100% de los turnos con trabajador genera la tasa esperada).
- **SC-003**: El 100% de las órdenes que intentan asignar un segundo aldeano a una granja ocupada se rechaza y nunca hay más de un trabajador por granja.
- **SC-004**: El 100% de las colocaciones de granja lejos de un molino o centro urbano terminado se rechaza sin gastar madera; el 100% de las colocaciones válidas se acepta.
- **SC-005**: Las reservas de madera cuadran en el 100% de las secuencias de construcción y cancelación de granjas (gasto y reembolso exactos), y la comida depositada coincide exactamente con la producida.
- **SC-006**: Repetir una partida con la misma semilla y las mismas órdenes (incluidas granjas) produce el mismo estado al final de cada turno en el 100% de los casos.
- **SC-007**: Un jugador nuevo identifica, sin instrucciones, cómo construir y poner a trabajar una granja en menos de 30 segundos.
- **SC-008**: Resolver un turno con varias granjas activas y todos los aldeanos sigue tardando menos de 2 segundos.

## Assumptions

- Se parte de las specs 001 (escenario, recolección, orden de resolución), 002 (producción), 003 (obras y construcción cooperativa) y 004 (molino, depósito más cercano), que se reutilizan.
- Solo existe un tipo de granja; mejoras tecnológicas, reposición de granjas y otras formas de producir comida quedan para specs posteriores.
- Los nombres, iconos y arte de la granja son propios (principio de Originalidad de la constitución); "granja" es un nombre descriptivo provisional.
- No hay combate ni destrucción de edificios en esta versión, por lo que una granja terminada no desaparece.
- Los valores numéricos (coste 60 de madera, esfuerzo 3, huella 3×3, tasa de 2 de comida por turno) son provisionales y se ajustan como datos sin tocar código.
- Solo hay un jugador humano con interfaz; la IA no construye granjas en esta feature.
