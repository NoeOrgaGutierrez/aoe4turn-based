# Feature Specification: Casas y límite de población

**Feature Branch**: `feature/003-casas-poblacion`

**Created**: 2026-12-11

**Status**: Draft

**Input**: User description: "Issue #19 — 003 Casas y límite de población. Como jugador quiero que haya un límite de población que amplío construyendo casas, para que crecer tenga un coste. Incluye HUD con población actual/máxima, bloqueo de producción al llegar al máximo, construcción de casas por aldeanos (madera, varios turnos, progreso visible, más aldeanos construyen más rápido). Hoja de ruta: versión 0.2 Economía, orden 003."

## Clarifications

### Session 2026-12-11

**Resueltas por defecto (valores razonables, ajustables como datos; a confirmar por Noe en `/speckit-clarify`):**

- Población actual: número de unidades vivas del jugador (aldeanos) más los aldeanos que están en la cola de producción (se reserva el hueco al encargar, y se libera si se cancela).
- Población máxima inicial: 5 por el centro urbano (cada aldeano cuenta 1). Cada casa terminada suma +5. Tope absoluto de población máxima: 200.
- Coste de una casa: 50 de madera, pagados al ordenar la construcción (se reembolsan íntegros si se cancela antes de empezar a construir; si ya se ha empezado, se pierde).
- Esfuerzo de construcción de una casa: 6 "aldeano-turno". Un aldeano construyendo aporta 1 por turno; con N aldeanos el progreso avanza N por turno (la casa tarda 6 turnos con 1 aldeano, 3 con 2, 2 con 3). Se admite un máximo de 5 constructores simultáneos por casa.
- Una casa ocupa 4 casillas lógicas (huella de 2×2). La casilla pulsada por el jugador es la esquina superior izquierda de la huella. Se coloca solo si las 4 casillas están libres, son transitables y no tienen unidad, recurso ni otro edificio, y el aldeano que la ordena puede llegar junto a alguna de ellas. La huella es un dato del edificio (ancho × alto).
- La obra es un edificio "en construcción": ocupa sus 4 casillas desde que se ordena, es visible con una barra de progreso y no suma población máxima hasta terminar.
- Si la unidad que construye recibe otra orden o muere, el progreso se conserva; otro aldeano puede continuar la obra. Una obra sin constructores no avanza ni se pierde.
- Con la población al máximo no se pueden encargar más unidades; si el máximo baja o la cola ya estaba encolada, lo ya encolado conserva su hueco. (En esta versión el máximo nunca baja.)
- Los aldeanos que construyen no recolectan mientras tanto; al terminar la casa quedan inactivos.
- Las casas no tienen salud ni pueden ser atacadas ni destruidas en esta feature.
- El estado de población, obras y casas forma parte del estado de la partida (se guarda y restaura).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Ver y respetar el límite de población (Priority: P1)

El HUD muestra siempre "población actual / máxima". Cuando la población alcanza el máximo, el jugador no puede encargar más aldeanos: el botón queda desactivado y explica el motivo.

**Why this priority**: Es el límite que da sentido a la feature; sin él, las casas no aportan nada.

**Independent Test**: Se llega a la población máxima y se comprueba que el HUD muestra n/n y que el centro urbano rechaza nuevos encargos.

**Acceptance Scenarios**:

1. **Given** el inicio de la partida, **When** el jugador mira el HUD, **Then** ve la población actual y la máxima (p. ej. 3/5).
2. **Given** población actual inferior a la máxima, **When** el jugador encarga un aldeano, **Then** la población actual del HUD sube en 1 al encargarlo.
3. **Given** población actual igual a la máxima, **When** el jugador mira el panel del centro urbano, **Then** el botón "Aldeano" está desactivado e indica "Población al máximo – construye casas".
4. **Given** población al máximo, **When** se intenta encargar igualmente, **Then** el juego rechaza el encargo sin descontar recursos.
5. **Given** un aldeano en cola, **When** se cancela, **Then** la población actual baja en 1.

---

### User Story 2 - Construir una casa (Priority: P1)

El jugador selecciona un aldeano, elige "Construir casa" y una zona libre de 2×2 casillas. Si tiene madera suficiente, se descuenta el coste, el aldeano va junto a la obra y empieza a construir. Tras varios turnos la casa se completa y la población máxima sube.

**Why this priority**: Es la forma de ampliar el límite; completa el ciclo "crecer cuesta".

**Independent Test**: Con madera suficiente, se ordena una casa con un aldeano, se pasan los turnos necesarios y se comprueba que la casa existe y el máximo sube en 5.

**Acceptance Scenarios**:

1. **Given** un aldeano seleccionado y madera igual o superior al coste, **When** elige "Construir casa" y pulsa una casilla que sea esquina superior izquierda de una zona 2×2 válida, **Then** la madera baja exactamente en el coste, aparece la obra ocupando esas 4 casillas y el aldeano se dirige a ella.
2. **Given** madera inferior al coste, **When** el jugador mira la acción "Construir casa", **Then** está desactivada y muestra el coste.
3. **Given** una zona 2×2 en la que alguna casilla está ocupada, no es transitable, tiene recurso o se sale del mapa, **When** el jugador intenta colocar la casa, **Then** se rechaza sin gastar madera y se indica el motivo.
4. **Given** el aldeano junto a la obra, **When** se resuelve un turno, **Then** el progreso sube en 1 y lo ve en la barra de la obra.
5. **Given** una obra con el progreso a un turno de completarse, **When** se resuelve el turno, **Then** la casa queda terminada, la población máxima sube en 5 y el aldeano queda inactivo.
6. **Given** una obra sin comenzar, **When** el jugador la cancela, **Then** se reembolsa la madera y las 4 casillas quedan libres.

---

### User Story 3 - Construir entre varios aldeanos (Priority: P2)

Varios aldeanos pueden ayudar en la misma obra; cuantos más haya, más rápido avanza.

**Why this priority**: Añade decisión estratégica (repartir mano de obra) pero la feature ya es jugable sin ella.

**Independent Test**: Se asignan 2 aldeanos a una obra y se comprueba que el progreso por turno es el doble que con 1.

**Acceptance Scenarios**:

1. **Given** una obra en curso, **When** el jugador ordena a otro aldeano ayudar en ella (clic derecho sobre la obra), **Then** se dirige a la obra y empieza a construir al llegar.
2. **Given** 2 aldeanos construyendo, **When** se resuelve un turno, **Then** el progreso sube en 2.
3. **Given** la obra ya tiene el máximo de constructores, **When** otro aldeano intenta ayudar, **Then** la orden se rechaza indicando que la obra está llena.
4. **Given** una obra en la que un constructor es reasignado, **When** se resuelve el turno, **Then** el progreso se conserva y avanza solo con los constructores que quedan.

---

### Edge Cases

- Dos aldeanos ordenan construir en zonas que se solapan (comparten alguna casilla) en el mismo turno: se aplica el orden de resolución de la spec 001; el primero la obtiene y el segundo recibe rechazo sin gastar madera.
- Un aldeano debe construir pero la obra queda rodeada y sin acceso: espera sin perder progreso ni madera.
- Se alcanza el tope absoluto de población máxima: construir más casas sigue permitido pero no sube el máximo; se avisa al jugador.
- Un aldeano muere o es retirado durante la obra: el progreso se conserva.
- El máximo sube en el mismo turno en que se completa una casa: el encargo de unidades puede hacerse desde el turno siguiente.
- La casa se completa con aldeanos alrededor: no hay solapamiento porque la obra ya ocupaba las 4 casillas; los aldeanos construyen desde casillas adyacentes a la huella.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: El HUD MUST mostrar en todo momento la población actual y la máxima del jugador.
- **FR-002**: La población actual MUST contar las unidades vivas del jugador y los aldeanos en cola de producción; la población máxima inicial y la aportación de cada casa MUST definirse como datos configurables.
- **FR-003**: Con población actual igual o superior a la máxima, el juego MUST rechazar cualquier encargo de unidades sin descontar recursos, y el botón de producción MUST mostrarse desactivado con el motivo.
- **FR-004**: El jugador MUST poder ordenar a un aldeano construir una casa sobre una zona de 2×2 casillas libres, transitables y vacías (la casilla pulsada es la esquina superior izquierda), siempre que tenga madera suficiente; la acción MUST mostrar su coste y estar desactivada sin madera.
- **FR-005**: Al ordenar la construcción, el juego MUST descontar el coste en madera en ese momento y crear una obra que ocupa las 4 casillas de la huella.
- **FR-006**: Los aldeanos constructores MUST desplazarse a una casilla adyacente a la huella de la obra y, una vez allí, cada uno MUST aportar 1 de progreso por resolución de turno.
- **FR-007**: La obra MUST mostrar su progreso (barra o porcentaje) de forma visible y legible.
- **FR-008**: Varios aldeanos MUST poder trabajar en la misma obra, sumándose sus aportaciones, hasta el máximo de constructores definido como dato.
- **FR-009**: Al completarse la obra, las 4 casillas MUST pasar a ser una casa terminada, la población máxima MUST aumentar según los datos de la casa (respetando el tope absoluto) y los constructores MUST quedar inactivos.
- **FR-010**: El jugador MUST poder cancelar una obra aún sin progreso, reembolsándose el coste completo; con progreso, la cancelación no reembolsa.
- **FR-011**: Una obra MUST conservar su progreso si sus constructores dejan de trabajar, y cualquier aldeano MUST poder continuarla.
- **FR-012**: Coste, esfuerzo de construcción, aportación a la población, máximo de constructores y población máxima inicial MUST definirse como datos (el edificio "casa" es contenido, no lógica fija).
- **FR-013**: Población, obras y casas MUST formar parte del estado de la partida y ser serializables.
- **FR-014**: La construcción MUST resolverse de forma determinista a partir del estado y la semilla, respetando el orden de resolución de la spec 001; dos edificios o unidades MUST NOT ocupar la misma casilla.

### Key Entities

- **Población**: contador actual (unidades vivas + en cola) y límite máximo (base + casas terminadas, con tope).
- **Casa (edificio)**: tipo de edificio definido por datos (coste en madera, esfuerzo, población que aporta, huella de 2×2 = 4 casillas).
- **Obra**: casa en construcción; posición, progreso acumulado, constructores asignados y estado (en curso / terminada).
- **Aldeano constructor**: aldeano con orden de construir o ayudar en una obra concreta.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Un jugador entiende en menos de 10 segundos, sin instrucciones, que su población está limitada y cuánto le queda, viendo solo el HUD.
- **SC-002**: El 100% de los intentos de encargar unidades con la población al máximo se rechazan sin consumir recursos.
- **SC-003**: Una casa con esfuerzo E y N constructores trabajando completa su obra exactamente tras ⌈E/N⌉ resoluciones de turno en el 100% de los casos (N constante).
- **SC-004**: El 100% de las casas terminadas aumenta la población máxima exactamente en el valor definido (hasta el tope), y ninguna obra incompleta lo aumenta.
- **SC-005**: Las reservas de madera cuadran en el 100% de las secuencias de construcciones y cancelaciones (gasto y reembolso exactos).
- **SC-006**: Repetir una partida con la misma semilla y las mismas órdenes (incluidas construcciones) produce el mismo estado al final de cada turno en el 100% de los casos.
- **SC-007**: Resolver un turno con varias obras y todos los aldeanos activos sigue tardando menos de 2 segundos.

## Assumptions

- Se parte de las specs 001 (escenario, recolección, órdenes, orden de resolución) y 002 (producción de aldeanos y cola); esta feature modifica la producción para respetar la población.
- Los aldeanos iniciales del escenario cuentan para la población actual; el escenario inicial no supera la población máxima inicial.
- Solo existe un tipo de edificio construible (casa); otros edificios y tipos de unidad quedan para specs posteriores.
- No hay combate ni destrucción de edificios en esta versión, por lo que la población máxima no disminuye.
- Los valores numéricos son provisionales y se ajustan como datos sin tocar código.
- Solo hay un jugador humano con interfaz; la IA no construye casas en esta feature.
