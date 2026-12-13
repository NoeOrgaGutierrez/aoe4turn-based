# Feature Specification: Arte del cuartel

**Feature Branch**: `feature/issue-106-20261213-1137`

**Created**: 2026-12-13

**Status**: Draft

**Issue**: #106

**Input**: User description: "Arte del cuartel (issue #106, spec 015). Solo arte, una única historia de usuario."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - El cuartel tiene su propio dibujo (Priority: P1)

Como jugador quiero que el cuartel tenga su propio dibujo en pixel art, con el mismo estilo que la casa, el
aserradero o el molino, para reconocerlo de un vistazo cuando se pueda construir.

El cuartel es medieval y propio: más robusto que una casa, de piedra y madera, con un patio pequeño de
entrenamiento, algún escudo o soporte de armas y un estandarte con el color del jugador. Se entrega todo el
conjunto de arte en un único PR: las 4 fases de obra (solar, media obra, obra avanzada y terminado), la versión
terminada con estandarte ondeando, el icono del botón de construir y el retrato del panel de selección.

**Why this priority**: Es la única historia de la feature; sin este arte, #25 (construcción, coste y unidades del
cuartel) no tiene qué mostrar.

**Independent Test**: Revisar cada imagen del cuartel (fases, terminado, icono y retrato) junto a las de la
casa, el aserradero y el molino, y comprobar huella, estilo y color de equipo. No requiere que el cuartel
aparezca en la partida.

**Acceptance Scenarios**:

1. **Given** el cuartel terminado, **When** se compara con la casa, el aserradero y el molino, **Then** tiene el
   mismo estilo, escala, luz y vista isométrica, y se distingue de ellos por la silueta.
2. **Given** el cuartel en obras, **When** avanza la construcción, **Then** hay 4 fases como en los demás
   edificios: solar, media obra, obra avanzada y terminado.
3. **Given** el cuartel de cualquier jugador, **When** se mira, **Then** el estandarte toma el color del jugador y
   ondea como en los demás edificios.
4. **Given** la interfaz, **When** el cuartel se pueda seleccionar, **Then** ya existen su icono y su retrato, con
   el mismo estilo que los de los demás edificios.
5. **Given** cualquier imagen del cuartel, **When** se abre, **Then** no sale recortada ni flotando y respeta la
   huella del edificio.
6. **Given** el juego tal como está, **When** se juega una partida, **Then** nada cambia: el cuartel aún no
   aparece, no tiene coste ni datos de juego (eso es #25).

---

### Edge Cases

- El dibujo del cuartel es más alto o ancho que el de la casa: aun así debe caber en su huella y no invadir
  casillas vecinas.
- La IA devuelve un dibujo recortado, vacío, con texto o con elementos copiados de otro juego: se descarta y se
  repite con otra semilla.
- El estandarte no se separa bien del resto de azules del dibujo (puertas, escudos): la máscara de color de
  equipo debe incluir solo el estandarte y los paños previstos, no la ropa ni la piedra.
- Las fases de obra deben parecerse entre sí (mismo solar y misma huella) para que la progresión se lea.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: El cuartel DEBE tener un dibujo terminado en pixel art con la misma vista isométrica, escala, luz,
  paleta y contorno que los demás edificios.
- **FR-002**: El cuartel DEBE tener 4 fases de obra: solar, media obra, obra avanzada y terminado, con la misma
  huella en todas.
- **FR-003**: El cuartel terminado DEBE incluir un estandarte con el color del jugador (máscara de color de
  equipo) y la animación de ondeo, igual que los demás edificios.
- **FR-004**: El cuartel DEBE tener icono (botón de construir) y retrato (panel de selección) en el mismo estilo
  que los de los demás edificios.
- **FR-005**: El diseño DEBE ser propio: de piedra y madera, más robusto que una casa, con patio de
  entrenamiento, escudos o soporte de armas y estandarte; sin copiar el de ningún otro juego.
- **FR-006**: Ninguna imagen DEBE salir recortada, vacía ni flotando, y todas DEBEN respetar la huella del
  edificio.
- **FR-007**: El arte DEBE dibujarse con el flujo de arte con IA (`docs/ART.md`) y quedar registrado en el
  catálogo de arte con claves de la misma forma que las de los demás edificios.
- **FR-008**: La feature NO DEBE cambiar reglas, costes ni datos del juego ni hacer que el cuartel aparezca en
  la partida.

### Key Entities

- **Cuartel (arte)**: conjunto de imágenes del edificio: 4 fases, terminado animado con su máscara de color de
  equipo, icono y retrato.
- **Huella**: casillas que ocupa el cuartel en el mapa; el dibujo debe ajustarse a ella.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Al ver el cuartel terminado junto a la casa, el aserradero y el molino, quien lo mira lo distingue
  de ellos solo por la silueta (sin leer texto).
- **SC-002**: Existen las 4 fases de obra, el terminado animado, el icono y el retrato (7 imágenes de juego más
  la máscara de equipo y la animación), y el 100 % pasa la revisión visual de recorte, vacío y huella.
- **SC-003**: El estandarte cambia de color entre al menos dos jugadores distintos sin alterar ninguna otra parte
  del dibujo.
- **SC-004**: Los tests existentes del juego siguen pasando sin modificarse, y el cuartel no aparece en ninguna
  partida.
- **SC-005**: Todo el arte nuevo cabe en un único PR de implementación que Noe puede revisar y aprobar de una
  vez.

## Assumptions

Valores por defecto elegidos al no estar especificados en el issue (Noe puede cambiarlos con `/speckit-clarify`):

- **Huella 3×3 casillas**: el cuartel es más robusto que la casa (2×2); es el mismo tamaño que el centro urbano
  y la granja. La huella definitiva y los datos del edificio se fijan en #25; si allí cambia, se ajusta el arte.
- **Sin animación de aspas ni humo**: el terminado solo anima el estandarte (como el aserradero o el campamento de minería);
  se puede añadir humo de una antorcha o brasero más adelante.
- **Tres fases de obra más el terminado**, con las mismas descripciones genéricas de obra que el resto de
  edificios (estacas, cimientos, estructura sin tejado).
- **Icono y retrato salen del dibujo del edificio terminado**, como los de los demás edificios.
- **Estilo visual**: pixel art de referencia `art/reference/pixel-art-prueba.png` y flujo de `docs/ART.md`
  (guía 3D → IA → pixel art → hojas); semilla fija y nombre de catálogo `barracks`.
- **Una sola historia, un único PR de implementación**: el pedido de arte es pequeño (4 fases más icono y
  retrato, muy por debajo del límite de unas 100 imágenes por pedido).
- **Nombre en el juego**: «Cuartel»; no se usan nombres, textos ni arte de otros juegos (constitución,
  principio I). Solo se usan herramientas y modelos gratuitos ya registrados en `CREDITS.md`.
- **Fuera de alcance**: construcción, coste, unidades que entrena, cola de producción, datos del juego y su
  aparición en partida (#25); animaciones de entrenamiento y unidades militares.
