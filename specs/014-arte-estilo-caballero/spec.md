# Feature Specification: Arte pixel art con IA local

**Feature Branch**: `feature/014-arte-estilo-caballero`

**Created**: 2026-12-12

**Status**: Draft

**Input**: Issue #85. Que el arte del juego sea pixel art isométrico de buena calidad, con personajes de proporciones normales, sin gastar dinero: se parte de modelos y animaciones 3D con licencia CC0 (Quaternius), se renderizan con Blender y se convierten a pixel art. El 2026-12-12 Noe pidió renovarlo todo con una IA ejecutada en su PC (ver Clarifications). Sustituye el enfoque anterior de esta misma spec (modelos hechos por código con el estilo del caballero). Hoja de ruta: versión 0.3 Presentación.

## Clarifications

### Session 2026-12-12 (cambio de rumbo)

Noe vio el aldeano hecho por código (PR #95) y lo rechazó. Decisiones suyas:

- Estilo → **pixel art**, no 3D suave.
- Personajes → **proporciones normales**; descartado el estilo cabezón.
- Coste → **cero**: nada de packs ni servicios de pago.
- Origen → modelos y animaciones gratuitos de Quaternius (licencia CC0): ropa de campesino, cabezas y peinados, y bibliotecas de animaciones.

Se mantiene de la versión anterior:

- Esta feature cambia **solo el arte**: reglas, controles, interfaz, claves de catálogo, animaciones y direcciones existentes se conservan.
- El arte actual (006) sigue en el juego hasta que cada historia lo sustituya, para que siempre arranque y sea jugable.
- El aldeano va primero y no se sigue hasta que Noe lo apruebe.

Casilla: **64×32**, decidido por Noe en el issue #85 (FR-014).

### Session 2026-12-12 (IA local)

Indicaciones de Noe:

- Renovar **todos** los modelos del juego con una IA ejecutada **en local**, con buena calidad.
- Trabajo ágil y autónomo, sin pasar por las fases SDD, pero dejando los `.md` como si se hubieran seguido.

Consecuencias, interpretadas a partir de esas indicaciones:

- Todas las historias de arte van en **un solo PR**; la parada tras el aldeano (FR-005, SC-001) deja de aplicarse. Noe revisa el conjunto en el PR.
- Blender deja de ser el origen de todo el arte: solo da las poses del aldeano. La IA dibuja el resultado final a partir de guías propias con la huella exacta.
- La IA debe permitir usar sus imágenes en el juego, sin coste, y funcionar en el PC de Noe.
- Los efectos y los marcadores del mapa siguen dibujados por el juego: son partículas y formas que se calculan en cada momento, no modelos.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Aldeano en pixel art (Priority: P1)

El jugador ve a sus aldeanos como campesinos de proporciones normales en pixel art nítido: se reconocen por la silueta, la ropa y la herramienta que llevan. Se mueven y trabajan con las mismas acciones de ahora (reposo, caminar, talar, recoger bayas, picar, construir, cultivar y caminar con cada tipo de carga) en las 8 direcciones, y su color de equipo identifica al jugador.

**Why this priority**: Es la unidad que más se ve y la prueba del estilo. Si Noe no lo aprueba, el resto del arte no debe empezar.

**Independent Test**: Revisar la hoja de muestra del PR (el aldeano sobre el mapa del juego, a tamaño real y ampliado, en las dos resoluciones) y abrir la partida para comprobar cada acción.

**Acceptance Scenarios**:

1. **Given** el aldeano en la partida, **When** Noe lo revisa, **Then** ve un campesino de proporciones normales, en pixel art de bordes nítidos, con pocos colores y contorno, sin aspecto de imagen 3D reducida ni borrosa.
2. **Given** un aldeano en cualquier animación y dirección, **When** se muestra, **Then** aparece completo, con la herramienta o la carga en las manos y sin recortes en el borde de la celda.
3. **Given** una animación en marcha, **When** pasan sus fotogramas, **Then** el movimiento es fluido y los colores y el contorno no parpadean de un fotograma a otro.
4. **Given** talar, picar, construir, cultivar y recoger bayas, **When** se ven a zoom normal, **Then** se distinguen entre sí por el gesto o la herramienta.
5. **Given** cada animación que el juego usa hoy, **When** la unidad ejecuta la acción, **Then** existe su sprite con la misma clave de catálogo y el juego lo reproduce sin cambios de comportamiento.
6. **Given** dos jugadores, **When** se ven sus aldeanos, **Then** el color de equipo de la ropa los distingue.
7. *(Retirado el 2026-12-12: todo el arte se entrega junto.)*

---

### User Story 2 - Edificios en pixel art (Priority: P1)

El jugador ve centro urbano, casa, aserradero, molino, campamento de minería y granja en el mismo pixel art que el aldeano, ocupando exactamente su huella, con sus etapas de obra y sus estados (por ejemplo, granja sembrada → creciendo → lista → agotada), y con color de equipo.

**Why this priority**: Son lo más grande del mapa y lo que más define su aspecto.

**Independent Test**: Colocar y construir cada edificio y comprobar huella, etapas y estados; revisar la imagen de cada uno.

**Acceptance Scenarios**:

1. **Given** un edificio completado, **When** se dibuja, **Then** ocupa exactamente su huella en casillas, no invade vecinas y no queda recortado.
2. **Given** una obra en curso, **When** su progreso cruza un umbral, **Then** se muestra la etapa de obra correspondiente y, al terminar, el modelo final.
3. **Given** la granja, **When** cambia de estado, **Then** cada estado tiene su aspecto propio.
4. **Given** edificios de dos jugadores, **When** se miran, **Then** el color de equipo los distingue.

---

### User Story 3 - Terreno y recursos en pixel art (Priority: P2)

El jugador ve hierba, tierra, agua con orilla, árboles (con tocón al agotarse), arbustos de bayas, oro y piedra con el mismo estilo, y sus etapas de agotamiento se distinguen de un vistazo.

**Why this priority**: Completa la coherencia visual, pero el mapa ya es legible con el arte actual.

**Independent Test**: Abrir el mapa, agotar recursos y comprobar que cada etapa se distingue; revisar que el terreno encaja sin huecos.

**Acceptance Scenarios**:

1. **Given** un árbol, un arbusto, una mina de oro y una de piedra, **When** se miran a zoom normal, **Then** se distinguen entre sí sin leer texto y no aparecen recortados.
2. **Given** un recurso que cruza un umbral de agotamiento, **When** se dibuja, **Then** pasa a su etapa siguiente (árbol → tocón, lleno → medio → vacío).
3. **Given** terrenos contiguos, **When** se muestran, **Then** las casillas encajan sin huecos ni bordes duros.

---

### User Story 4 - Efectos e iconos en pixel art (Priority: P2)

El jugador ve polvo, astillas, chispas, iconos, retratos y marcadores con el mismo estilo, y siguen siendo claros y legibles.

**Why this priority**: Remata el conjunto; el juego es jugable sin esto.

**Independent Test**: Provocar cada efecto y revisar iconos, retratos y marcadores en pantalla.

**Acceptance Scenarios**:

1. **Given** una acción que produce un efecto (talar, picar, construir, caminar), **When** ocurre, **Then** se ve el efecto con el nuevo estilo.
2. **Given** la interfaz y el mapa, **When** se muestran iconos, retratos y marcadores, **Then** son legibles y coherentes con el resto del arte.

---

### User Story 5 - Regeneración del arte bajo demanda (Priority: P3)

Noe puede lanzar manualmente una regeneración del arte que abre un PR con los resultados, para repetir el proceso sin trabajo manual (antes T042 de la 006).

**Why this priority**: Comodidad de mantenimiento; solo tiene sentido cuando todo el arte esté aprobado, para no sustituir arte bueno por roto.

**Independent Test**: Lanzar la regeneración y comprobar que abre un PR sin diferencias visibles si nada cambió.

**Acceptance Scenarios**:

1. **Given** todo el arte aprobado, **When** Noe lanza la regeneración, **Then** se abre un PR con el arte regenerado.
2. **Given** arte aún sin aprobar, **When** se intenta activar, **Then** no se activa.
3. **Given** que los archivos de flujos de trabajo no pueden ser subidos por el bot, **When** llegue esta historia, **Then** se avisa a Noe para que los suba.

---

### Edge Cases

- ¿Y si la IA o Blender no se pueden ejecutar? La tarea queda pendiente y se avisa al principio del resumen; nunca se sustituye por dibujo 2D ni por código sin ejecutar.
- ¿Y si un fotograma sale recortado, vacío, flotando o incompleto? Se corrige antes de abrir el PR.
- ¿Y si la IA añade figuras, cambia la postura o inventa piezas? Se descarta esa imagen y se corrige la guía o la descripción.
- ¿Y si regenerar cambia unos pocos píxeles? Se admite mientras no se aprecie a simple vista: el arte bueno es el que está guardado en el repositorio y solo cambia si un PR lo cambia.
- ¿Y si falta una animación gratuita (picar, martillear)? Se adapta otra del mismo origen; si no queda bien, se avisa a Noe en el PR.
- ¿Y si un modelo tiene una licencia distinta de CC0 o CC-BY? No se usa.
- ¿Y si el peso del arte hace crecer la versión web? Debe seguir por debajo de 60 MB.
- ¿Qué pasa con las claves de catálogo usadas por partidas o escenas? Se conservan para que nada deje de encontrar su sprite.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Los sprites DEBEN salir de una IA ejecutada en local, a partir de guías propias, y convertirse a pixel art con un proceso automático; no se admite sustituirlos por código sin ejecutar.
- **FR-002**: El aldeano DEBE tener proporciones humanas normales y ropa de campesino, y leerse como pixel art: bordes nítidos, paleta limitada y contorno, sin semitransparencias ni desenfoque.
- **FR-003**: El aldeano DEBE conservar las animaciones, direcciones y claves de catálogo actuales (reposo, caminar, talar, bayas, picar, construir, cultivar y caminar con cada carga, en 8 direcciones) con máscara de color de equipo.
- **FR-004**: El PR DEBE incluir imágenes de muestra del arte nuevo sobre el mapa del juego.
- **FR-005**: *(Retirado el 2026-12-12: todo el arte se entrega en un PR.)*
- **FR-006**: Los edificios (centro urbano, casa, aserradero, molino, campamento de minería, granja) DEBEN ocupar exactamente su huella y conservar sus etapas de obra y estados.
- **FR-007**: El terreno y los recursos (hierba, tierra, agua con orilla, árbol con tocón, bayas, oro, piedra) DEBEN conservar sus etapas de agotamiento y encajar sin huecos.
- **FR-008**: Los iconos, retratos y paneles DEBEN rehacerse en el mismo pixel art. Los efectos y marcadores, que dibuja el juego, quedan como están y se valorarán aparte.
- **FR-009**: Cámara, escala y reglas de conversión a pixel art DEBEN ser comunes a todo el arte y estar definidas en un único lugar compartido.
- **FR-010**: Ningún fotograma DEBE tocar el borde de su celda (salvo el terreno y los edificios en la línea de su huella) ni estar vacío; un test automático lo comprueba.
- **FR-011**: Antes de abrir el PR de cada historia se DEBE abrir y revisar cada imagen generada; ninguna pieza recortada, flotando o ausente, y el PR describe lo que se ve.
- **FR-012**: Al completar cada historia se DEBE eliminar el generador 2D (`art/gen_us*.gd`) que sustituye.
- **FR-013**: La simulación NO DEBE cambiar y todos los tests existentes DEBEN seguir pasando.
- **FR-014**: La casilla es de **64×32** para todo el arte (decisión de Noe).
- **FR-015**: La regeneración manual (historia 5) SOLO DEBE activarse cuando todo el arte nuevo esté aprobado.
- **FR-016**: Cualquiera con una tarjeta gráfica compatible DEBE poder repetir la generación con lo guardado en el repositorio y las instrucciones de `docs/ART.md`. No se exige que dos generaciones sean idénticas píxel a píxel.
- **FR-017**: Todo modelo, textura o animación externo DEBE ser gratuito y de licencia CC0 o CC-BY, y registrarse en `CREDITS.md` con autor, fuente y licencia (Principio I de la constitución).
- **FR-018**: En el repositorio solo DEBEN guardarse los archivos externos que se usan, no los packs completos.
- **FR-019**: El modelo de IA DEBE ejecutarse en local, ser gratuito y tener una licencia que permita usar sus imágenes en el juego, y constar en `CREDITS.md`. No se le DEBE dar arte de otros juegos ni pedirle que los imite (Principio I).

### Key Entities

- **Guía**: maqueta propia con la forma, la huella y la postura exactas que la IA redibuja.
- **Sprite / fotograma**: imagen isométrica obtenida de una guía para una animación, dirección y etapa concretas, con su clave de catálogo.
- **Hoja de muestra**: imagen del arte nuevo sobre el mapa para la aprobación de Noe.
- **Máscara de equipo**: zonas del sprite que toman el color del jugador.
- **Estilo común**: cámara, luz, escala, paleta y reglas de pixel art compartidas por todo el arte.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Noe aprueba el arte nuevo al revisar el PR.
- **SC-002**: El 100 % de los recursos externos usados son gratuitos y constan en `CREDITS.md` con licencia CC0 o CC-BY.
- **SC-003**: El 100 % de los fotogramas (con las excepciones de FR-010) quedan dentro de su celda y ninguno está vacío, comprobado por un test automático.
- **SC-004**: El 100 % de las animaciones, direcciones y claves de catálogo que el juego usa hoy siguen disponibles.
- **SC-005**: Cada edificio ocupa exactamente su huella en el 100 % de los casos.
- **SC-006**: Tras cada historia no queda ningún generador 2D de lo sustituido.
- **SC-007**: Todos los tests existentes siguen pasando y la partida se comporta igual que antes.
- **SC-008**: La versión web pesa menos de 60 MB.
- **SC-009**: El 100 % de los píxeles de los personajes son opacos o totalmente transparentes, y cada personaje usa como máximo 32 colores.

## Assumptions

- Modelos de origen del aldeano: versiones gratuitas de Quaternius «Modular Character Outfits - Fantasy», «Universal Base Characters» y «Universal Animation Library» 1 y 2, todas CC0.
- Esas bibliotecas incluyen gratis reposo, caminar, talar, cosechar, plantar y caminar con carga; picar y construir se adaptan de las existentes.
- Los edificios y recursos parten de guías propias hechas por código.
- Las caras apenas se aprecian a tamaño de juego; importa la silueta.
- Unidades y edificios militares (009–010) quedan fuera; usarán este estilo más adelante.
- No se cambian reglas, controles ni interfaz.
- Las historias 1 a 4 se entregan en un solo PR.
- Los archivos de `.github/workflows/` los sube Noe o Claude desde el chat, porque el bot no tiene permiso.
