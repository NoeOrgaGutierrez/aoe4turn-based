# Feature Specification: Fases de obra propias de cada edificio

**Feature Branch**: `feature/016-fases-obra-edificios`

**Created**: 2026-12-13

**Status**: Draft

**Input**: Issue #108. Que cada edificio en obra se reconozca antes de terminarse. Solo arte, sobre edificios que ya existen; los edificios terminados no cambian, salvo el campamento minero (oro y piedra). Una historia de usuario por edificio, en este orden: casa, aserradero, campamento minero, molino, centro urbano.

## User Scenarios & Testing *(mandatory)*

Además, el campamento minero terminado solo enseña oro, pero también sirve para entregar piedra, y debe verse que es de los dos recursos.

Hoy la casa, el aserradero, el molino y el campamento minero tienen casi las mismas fases de obra: un solar, unos postes y una caseta cuadrada de piedra. Al terminar, esa caseta se convierte de golpe en un cobertizo abierto o en una torre redonda. En la obra avanzada de la casa, el aserradero y el campamento minero faltan vigas del tejado, y la del centro urbano parece una torre más alta que ancha.

Cada historia es un PR que Noe puede ver y aprobar sin esperar a las demás. La primera (la casa) sirve para estrenar el dibujo con IA en GitHub (`docs/ART.md`): si algo no gusta, se corrige ahí antes de seguir.

Vocabulario: cada edificio tiene cuatro imágenes de construcción: **solar** (fase 0), **media obra** (fase 1), **obra avanzada** (fase 2) y el **edificio terminado** (fase 3). Esta feature rehace las fases 1 y 2 de los cinco edificios y, como única excepción, también la fase 3 (terminado) del campamento minero.

### User Story 1 - Casa (Priority: P1)

Como jugador quiero reconocer una casa mientras se construye: muros de entramado de madera y el armazón de un tejado a dos aguas.

**Why this priority**: Es la más sencilla y estrena el flujo de dibujo con IA. Fija el criterio de calidad para el resto.

**Independent Test**: Poner una casa en construcción y mirar sus fases 1 y 2 sin leer ningún texto; compararlas con la casa terminada.

**Acceptance Scenarios**:

1. **Given** una casa en media obra, **When** la miro sin leer nada, **Then** distingo que es una casa por su entramado de madera y no por una caseta de piedra.
2. **Given** una casa en obra avanzada, **When** la miro, **Then** se ve el armazón completo de un tejado a dos aguas, sin vigas cortadas ni piezas en el aire.
3. **Given** una casa terminada, **When** comparo su animación, icono y retrato con los de antes, **Then** son exactamente los mismos.

---

### User Story 2 - Aserradero (Priority: P2)

Como jugador quiero reconocer un aserradero en obra: un cobertizo abierto sobre postes, sin muros de piedra.

**Why this priority**: Su caseta de piedra es la que más contradice el edificio terminado, que es un cobertizo abierto.

**Independent Test**: Construir un aserradero y mirar sus fases 1 y 2.

**Acceptance Scenarios**:

1. **Given** un aserradero en media obra, **When** lo miro, **Then** veo postes gruesos y troncos, sin muros de piedra.
2. **Given** un aserradero en obra avanzada, **When** lo miro, **Then** el armazón del tejado del cobertizo está completo, sin vigas cortadas ni piezas en el aire.
3. **Given** un aserradero terminado, **When** comparo su animación, icono y retrato con los de antes, **Then** son exactamente los mismos.

---

### User Story 3 - Campamento minero (Priority: P3)

Como jugador quiero reconocer un campamento minero en obra: una caseta baja de piedra con el armazón de su tejado, y terminado con oro y piedra a la vista.

**Why this priority**: Ya parte de una caseta de piedra, así que el cambio de obra es menor que en los anteriores, pero le faltan vigas. Además, es el único edificio terminado que se redibuja, para que enseñe también la piedra.

**Independent Test**: Construir un campamento minero y mirar sus fases 1 y 2 y el edificio terminado, su icono y su retrato.

**Acceptance Scenarios**:

1. **Given** un campamento minero en media obra, **When** lo miro, **Then** veo los muros bajos de piedra de una caseta y montones de piedra, distinta de la casa y del aserradero.
2. **Given** un campamento minero en obra avanzada, **When** lo miro, **Then** el armazón del tejado está completo, sin vigas cortadas ni piezas en el aire.
3. **Given** un campamento minero terminado, **When** lo miro a tamaño de juego, **Then** veo oro y piedra con un peso visual parecido, y ambos son reconocibles como los de las minas de oro y de piedra (por ejemplo, un montón y una vagoneta de cada uno).
4. **Given** un campamento minero terminado, **When** lo comparo con el de antes, **Then** conserva la caseta, la huella, la escala y el estandarte, y solo cambian los recursos que muestra.
5. **Given** un campamento minero terminado, **When** miro su animación, su icono y su retrato, **Then** muestran también oro y piedra, igual que el edificio.

---

### User Story 4 - Molino (Priority: P4)

Como jugador quiero reconocer un molino en obra: una torre redonda a medio levantar.

**Why this priority**: Su silueta redonda es la más distinta, pero es un dibujo más delicado que los anteriores.

**Independent Test**: Construir un molino y mirar sus fases 1 y 2.

**Acceptance Scenarios**:

1. **Given** un molino en media obra, **When** lo miro, **Then** veo una base redonda de piedra que empieza a subir, no una caseta cuadrada.
2. **Given** un molino en obra avanzada, **When** lo miro, **Then** la torre redonda está levantada hasta una altura intermedia y se ve el armazón de su tejado cónico, sin piezas en el aire.
3. **Given** un molino terminado, **When** comparo su animación, icono y retrato con los de antes, **Then** son exactamente los mismos.

---

### User Story 5 - Centro urbano (Priority: P5)

Como jugador quiero reconocer un centro urbano en obra: una planta ancha con la base de la torre, no una torre entera.

**Why this priority**: Es el edificio más grande, con imágenes de más de 1,3 Mpx que cuestan más de dibujar; se deja el último.

**Independent Test**: Construir un centro urbano y mirar sus fases 1 y 2.

**Acceptance Scenarios**:

1. **Given** un centro urbano en media obra, **When** lo miro, **Then** veo una planta ancha con muros bajos y el arranque de la torre.
2. **Given** un centro urbano en obra avanzada, **When** lo miro, **Then** no parece una torre más alta que ancha: domina la planta ancha y la torre está a medias, sin vigas cortadas ni piezas en el aire.
3. **Given** un centro urbano terminado, **When** comparo su animación, icono y retrato con los de antes, **Then** son exactamente los mismos.

---

### Edge Cases

- Edificio en el último turno de obra: la obra avanzada debe anticipar el edificio terminado, de modo que el paso a terminado no sea un salto de forma.
- Edificios con color de equipo: las fases nuevas deben separar la máscara de color de equipo como las actuales.
- Imágenes grandes (centro urbano): se dibujan más pequeñas y se amplían, y aun así deben tener la misma nitidez de pixel art que el resto.
- Si una fase no sale bien al dibujarla, se deja la anterior en el juego y se avisa; no se sustituye por dibujo 2D hecho a mano ni por código sin ejecutar.
- La granja no entra: no se toca.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Cada edificio de la lista (casa, aserradero, campamento minero, molino, centro urbano) MUST tener una media obra y una obra avanzada propias, cuya forma y materiales anticipen el edificio terminado.
- **FR-002**: Las fases de obra de edificios distintos MUST poder distinguirse entre sí sin leer texto.
- **FR-003**: La obra avanzada de cada edificio MUST mostrar una estructura completa, sin vigas cortadas ni piezas en el aire.
- **FR-004**: Los edificios terminados, sus animaciones, iconos y retratos MUST quedar exactamente como están (mismos píxeles), con la única excepción del campamento minero (FR-010).
- **FR-005**: Las fases nuevas MUST conservar la huella, la escala, la luz, la paleta y el estilo pixel art del resto del arte, y mantener las mismas claves de catálogo y tamaños de celda.
- **FR-006**: El solar (fase 0) MAY seguir siendo común a todos los edificios y no se modifica.
- **FR-007**: La feature MUST NOT cambiar reglas, costes, turnos de construcción ni datos del juego.
- **FR-008**: El arte nuevo MUST generarse con las herramientas de arte con IA del repositorio (`docs/ART.md`), con recursos externos solo gratuitos y registrados en `CREDITS.md`.
- **FR-009**: Los edificios MUST entregarse en el orden del issue: casa, aserradero y campamento minero en su propio PR; molino y centro urbano juntos en otro, para dibujarlos a la vez (decisión de Noe, 2026-12-13), de modo que el juego arranque y sea jugable tras cada uno.
- **FR-010**: El campamento minero terminado, su animación, icono y retrato MUST mostrar oro y piedra con un peso visual parecido y reconocibles como los de las minas, conservando la caseta, la huella, la escala y el estandarte. Es la única excepción a FR-004.

### Key Entities

- **Fase de obra**: imagen de un edificio en construcción (solar, media obra, obra avanzada) que se muestra según el avance de la obra.
- **Edificio**: casa, aserradero, campamento minero, molino o centro urbano; cada uno con su silueta terminada, que sirve de referencia para sus fases.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Al enseñar a una persona las fases de media obra y obra avanzada de los cinco edificios, sin texto y mezcladas, identifica correctamente el edificio en al menos 4 de cada 5 casos.
- **SC-002**: En el 100 % de las obras avanzadas se comprueba a ojo, a tamaño de juego y ampliadas, que no hay vigas cortadas ni piezas en el aire.
- **SC-003**: El 100 % de las imágenes de edificios terminados, iconos y retratos, salvo las del campamento minero (FR-010), son idénticas, píxel a píxel, a las de antes.
- **SC-005**: En el campamento minero terminado, a tamaño de juego, una persona identifica oro y piedra sin texto, y ninguno de los dos domina claramente al otro.
- **SC-004**: Noe aprueba cada historia en su PR tras verla en el navegador, antes de pasar a la siguiente.

## Assumptions

Valores por defecto elegidos ante lo que el issue no concreta:

- **Qué es «media obra» y «obra avanzada»**: son las fases 1 y 2 de las cuatro de cada edificio; la 0 es el solar y la 3 el edificio terminado.
- **Forma de cada obra**: las descripciones de las historias salen del issue; el detalle de materiales (por ejemplo, tejas o paja sin colocar en el armazón) se deja al diseño y se juzga viendo la imagen.
- **PR por edificio** hasta el campamento minero; molino y centro urbano comparten PR (FR-009). Si Noe pide retoques tras ver el primero, se aplican en ese mismo PR de la casa y sus lecciones se aplican a los siguientes.
- **Reparto de pedidos**: no más de unas 100 imágenes por `pedido.txt` (`CLAUDE.md`); aquí son 2 imágenes por edificio, salvo el campamento minero, que suma además su edificio terminado con su animación, icono y retrato (el número exacto de imágenes se fija en el plan según las hojas actuales y no debe superar ese límite).
- **Prueba de «mismos píxeles»**: se comprueba comparando las hojas y los iconos de los edificios terminados antes y después de cada PR; en el campamento minero solo se comprueba que lo que no son recursos (caseta, huella, estandarte) se mantiene.
- **Comprobación de identificación (SC-001)**: es una prueba informal con Noe y quien quiera ayudar; no se exige un estudio formal.
- **Dependencias**: se usa el flujo de arte con IA ya existente (feature 014, `art/ia/`). No se numera como 015 porque ese número está reservado para el PR 107.
- **Fuera de alcance**: la granja, el solar, los edificios terminados (salvo el campamento minero), nuevas animaciones y cualquier cambio de reglas.
