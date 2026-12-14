# Feature Specification: Todo el arte con el estilo del explorador

**Feature Branch**: `feature/issue-134-20261214-1845`

**Created**: 2026-12-14

**Status**: Draft

**Input**: Issue #134. Que todo el juego parezca dibujado por la misma mano: redibujar el arte anterior con el sistema del explorador (código Godot, pixel art isométrico), que es el estilo que manda. Hoja de ruta: versión 0.3 Presentación.

## Contexto

El explorador se dibuja con código (`art/codigo/`), en pixel art isométrico, siguiendo `art/reference/estilo-isometrico.png` y las reglas de `docs/ART.md`. El resto del arte se hizo antes con otro sistema y, al verse junto al explorador, no coincide en colores, contorno, sombreado ni proporciones. Esta feature es **solo arte**: no cambian reglas, costes, tiempos ni datos del juego.

## User Scenarios & Testing *(mandatory)*

Cada historia es un PR independiente que se puede aprobar o corregir por separado. Mientras dure la feature conviven los dos estilos: cada historia sustituye solo lo suyo y el juego siempre arranca.

### User Story 1 - Aldeano quieto, andando y cargando (Priority: P1)

El jugador ve a su aldeano con el mismo estilo que el explorador, quieto, andando y cargando comida, madera, oro y piedra, en todas las direcciones. Se distingue del explorador a primera vista.

**Why this priority**: Es la unidad que más se ve y fija el diseño y la paleta de las personas; el aldeano que trabaja (historia 2) depende de él.

**Independent Test**: Poner aldeano y explorador juntos en el mapa y revisar cada dirección, cada carga y los fotogramas de andar.

**Acceptance Scenarios**:

1. **Given** un aldeano y el explorador juntos a tamaño de juego, **When** los veo, **Then** comparten contorno, luz, tonos y escala, y distingo cuál es cada uno sin leer nada.
2. **Given** el aldeano andando, quieto o cargando cualquier recurso, **When** cambian el fotograma o la dirección, **Then** es la misma persona (ropa, proporciones, colores).
3. **Given** un aldeano que carga comida, madera, oro o piedra, **When** lo veo, **Then** reconozco qué lleva.
4. **Given** el color de un jugador, **When** miro su aldeano, **Then** se ve con claridad de quién es.

---

### User Story 2 - Aldeano trabajando (Priority: P1)

El aldeano talando, minando, construyendo, recogiendo bayas y cultivando tiene el estilo del aldeano de la historia 1, con un gesto y una herramienta que distinguen cada trabajo.

**Why this priority**: Completa al aldeano; sin él habría dos aldeanos distintos según la acción.

**Independent Test**: Poner aldeanos en cada trabajo y compararlos con el aldeano de la historia 1.

**Acceptance Scenarios**:

1. **Given** un aldeano en cualquier trabajo, **When** lo comparo con el aldeano andando, **Then** es la misma persona.
2. **Given** los cinco trabajos, **When** los veo a tamaño de juego, **Then** distingo cada uno por el gesto o la herramienta.

---

### User Story 3 - Casa (Priority: P2)

La casa se redibuja con sus fases de obra, su animación, su icono y su retrato. Fija el nivel de detalle (textura, puertas, ventanas, objetos y vegetación) de los demás edificios.

**Why this priority**: Es el edificio más sencillo y sienta la referencia de detalle para los demás.

**Independent Test**: Ver la casa junto al explorador y recorrer su obra fase a fase.

**Acceptance Scenarios**:

1. **Given** la casa terminada junto al explorador y un aldeano, **When** los veo, **Then** comparten contorno, luz, tonos y escala.
2. **Given** la casa en obra, **When** avanza, **Then** cada fase lleva a la siguiente y su forma anticipa la casa terminada, como en la feature 016.
3. **Given** el menú, **When** miro su icono y su retrato, **Then** reconozco el mismo dibujo que hay en el mapa.

---

### User Story 4 - Aserradero (Priority: P2)

El aserradero, con lo mismo que la casa (fases de obra, animación, icono y retrato) y sin menos detalle que ella.

**Independent Test**: Igual que la historia 3, con el aserradero.

**Acceptance Scenarios**:

1. **Given** el aserradero, **When** lo comparo con la casa, **Then** no tiene menos detalle y se sigue reconociendo como aserradero.
2. **Given** el aserradero en obra, **When** avanza, **Then** cada fase anticipa el edificio terminado.

---

### User Story 5 - Molino (Priority: P2)

El molino, con lo mismo que la casa.

**Independent Test**: Igual que la historia 3, con el molino.

**Acceptance Scenarios**:

1. **Given** el molino, **When** lo comparo con la casa, **Then** no tiene menos detalle y se sigue reconociendo como molino.
2. **Given** el molino en obra, **When** avanza, **Then** cada fase anticipa el edificio terminado.

---

### User Story 6 - Campamento minero (Priority: P2)

El campamento minero, con lo mismo que la casa; se sigue viendo que es de oro y de piedra.

**Independent Test**: Igual que la historia 3, con las dos variantes del campamento.

**Acceptance Scenarios**:

1. **Given** el campamento de oro y el de piedra, **When** los veo, **Then** distingo cuál es cuál sin leer nada.
2. **Given** el campamento en obra, **When** avanza, **Then** cada fase anticipa el edificio terminado.

---

### User Story 7 - Centro urbano (Priority: P2)

El centro urbano, con lo mismo que la casa.

**Independent Test**: Igual que la historia 3, con el centro urbano.

**Acceptance Scenarios**:

1. **Given** el centro urbano, **When** lo comparo con la casa, **Then** no tiene menos detalle y destaca como el edificio principal.
2. **Given** el centro urbano en obra, **When** avanza, **Then** cada fase anticipa el edificio terminado.

---

### User Story 8 - Granja (Priority: P2)

La granja en todos sus estados (obra, plantada, creciendo, lista y agotada), con su icono y su retrato.

**Independent Test**: Ver la granja en cada estado junto a un edificio ya redibujado.

**Acceptance Scenarios**:

1. **Given** la granja en cada estado, **When** los veo seguidos, **Then** el cambio de uno al siguiente se entiende sin leer nada.
2. **Given** la granja en obra, **When** avanza, **Then** cada fase anticipa la granja terminada.

---

### User Story 9 - Árboles, bayas y minas (Priority: P2)

Los árboles, las bayas, la mina de oro y la mina de piedra, con sus etapas de vaciado.

**Independent Test**: Ver cada recurso lleno, a medias y casi agotado junto a un aldeano.

**Acceptance Scenarios**:

1. **Given** cualquier recurso, **When** lo miro sin leer nada, **Then** sé qué es igual de bien que antes del cambio.
2. **Given** un recurso que se vacía, **When** pasa de una etapa a otra, **Then** se ve que le queda menos.

---

### User Story 10 - Terreno (Priority: P3)

Hierba, tierra y agua animada con el estilo del explorador, sin que se note la repetición entre casillas.

**Independent Test**: Ver un mapa grande con los tres terrenos y buscar patrones repetidos a simple vista.

**Acceptance Scenarios**:

1. **Given** un mapa con hierba, tierra y agua, **When** lo miro a tamaño de juego, **Then** no se notan casillas repetidas y los bordes entre terrenos encajan.
2. **Given** el agua, **When** pasa el tiempo, **Then** se anima sin saltos bruscos.

---

### User Story 11 - Niebla de guerra (Priority: P3)

La niebla de guerra con el mismo estilo, que deja ver con claridad lo explorado y lo no explorado.

**Independent Test**: Explorar un trozo de mapa y revisar el borde de la niebla.

**Acceptance Scenarios**:

1. **Given** zonas exploradas y no exploradas, **When** las veo, **Then** distingo cada estado y el borde encaja con el terreno.

---

### User Story 12 - Interfaz (Priority: P3)

Iconos de recursos, población, cancelar y punto de reunión; retrato e iconos del aldeano; paneles de madera y piedra.

**Independent Test**: Abrir el menú de cada edificio y de un aldeano y compararlos con lo que se ve en el mapa.

**Acceptance Scenarios**:

1. **Given** el menú, **When** miro un icono o un retrato, **Then** reconozco el mismo dibujo que hay en el mapa.
2. **Given** la interfaz entera junto al mapa, **When** la veo, **Then** comparte estilo, y los textos siguen siendo legibles.

---

### Edge Cases

- Edificios y recursos con el color de varios jugadores a la vez: el color debe leerse sobre cualquier terreno.
- Una historia ya fusionada junto a otra pendiente: el juego muestra ambos estilos sin errores ni huecos.
- Un dibujo nuevo que, por tamaño o ancla distintos, desplace a una unidad o edificio respecto a su casilla.
- Sumas de comprobación de edificios terminados que dejan de coincidir al redibujarlos.
- Arte anterior sin script: se sustituye por uno nuevo, sin tocar a mano los PNG.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Todo el arte afectado (unidades, edificios, recursos, terreno, niebla e interfaz) MUST compartir contorno, luz, tonos, escala y nivel de detalle con el explorador, según `art/reference/estilo-isometrico.png` y `docs/ART.md`.
- **FR-002**: Cada dibujo MUST conservar su tamaño, su ancla, su número de fotogramas y su huella, para que el juego no cambie.
- **FR-003**: Cada edificio, recurso o unidad MUST seguir reconociéndose sin leer nada, al menos igual de bien que antes.
- **FR-004**: El aldeano MUST ser la misma persona en todos los fotogramas, direcciones y acciones, y distinguirse del explorador a primera vista.
- **FR-005**: Los edificios en obra MUST mostrar fases en las que cada una lleva a la siguiente y anticipa el edificio terminado (feature 016).
- **FR-006**: Cada edificio redibujado MUST tener al menos el detalle del anterior: textura, puertas, ventanas, objetos y vegetación.
- **FR-007**: El color de jugador MUST verse con claridad en sus unidades y edificios.
- **FR-008**: Los iconos y retratos del menú MUST ser el mismo dibujo que el del mapa.
- **FR-009**: El terreno MUST no mostrar repetición evidente entre casillas.
- **FR-010**: Cada dibujo del catálogo MUST salir de un script de `art/codigo/` y pasar su validación; no se editan PNG a mano.
- **FR-011**: Cada historia MUST sustituir solo su propio arte, de modo que el juego arranque y se pueda probar tras cada fusión.
- **FR-012**: La feature MUST NO cambiar reglas, costes, tiempos ni datos del juego, ni tocar al explorador.
- **FR-013**: Cada historia que redibuje un edificio terminado MUST actualizar las sumas de ese edificio en `tests/data/building_checksums.json`.
- **FR-014**: Al terminar, `CREDITS.md` MUST dejar de citar las herramientas del arte anterior.
- **FR-015**: Los recursos externos, si los hubiera, MUST ser gratuitos, CC0 o CC-BY, y estar en `CREDITS.md`.

### Key Entities

- **Dibujo del catálogo**: cada sprite, icono, retrato o tesela con su clave, tamaño, ancla, número de fotogramas y huella.
- **Script de arte**: el programa de `art/codigo/` que genera un dibujo y que lo valida.
- **Suma de edificio**: comprobación en `tests/data/building_checksums.json` que protege los edificios terminados.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Al terminar, el 100 % de los dibujos del catálogo salen de un script de `art/codigo/` y pasan la validación.
- **SC-002**: En una captura del mapa con explorador, aldeanos, edificios, recursos y terreno, Noe no distingue dos estilos de dibujo.
- **SC-003**: Noe identifica sin leer nada el 100 % de edificios, recursos y unidades de una captura de muestra.
- **SC-004**: Los tests existentes siguen pasando, sin cambios de reglas ni de datos de juego.
- **SC-005**: Cada una de las 12 historias llega en su propio PR y se puede aprobar o corregir por separado.
- **SC-006**: Ningún edificio redibujado tiene menos elementos de detalle que su versión anterior.

## Assumptions

- La feature #128 (explorador) está fusionada y su estilo es la referencia fija.
- El orden de las historias es el del issue; las 3 a 7 siguen el nivel de detalle fijado por la casa (3) y el aldeano de las historias 1 y 2 fija la paleta de las personas.
- No entran unidades ni edificios que aún no existen, como el cuartel (#25).
- Los dibujos se hacen con las reglas de arte del repositorio (`docs/ART.md`, bucle de generar, validar y revisar).
- La conservación de tamaño, ancla, fotogramas y huella se comprueba con la validación de arte y los tests existentes.
