# Feature Specification: Arte con el estilo del caballero (Blender)

**Feature Branch**: `feature/014-arte-estilo-caballero`

**Created**: 2026-12-12

**Status**: Draft

**Input**: User description: "Issue #85 — 014 Arte con el estilo del caballero (Blender). Que el arte del juego tenga la calidad y el estilo del caballero de muestra aprobado por Noe: modelos 3D hechos por código con Blender, con volumen, biseles, materiales e iluminación, convertidos a sprites isométricos. Sustituye el arte 2D dibujado con código de Godot de la 006. Hoja de ruta: versión 0.3 Presentación, después de la 006."

## Clarifications

### Session 2026-12-12

**Resueltas por defecto (ajustables en `/speckit-clarify`):**

- Resolución de casilla → **pendiente de decisión de Noe** (ver FR-014): mantener 64×32 o renderizar al doble para conservar el detalle al acercar el zoom. Por defecto se asume lo que apruebe Noe con la hoja de muestra del aldeano.
- Motor de render → decisión técnica de herramienta; se resuelve en `plan.md`. La spec solo exige que el resultado se parezca al caballero de muestra y sea reproducible.
- Esta feature cambia **solo el arte**: reglas, controles, interfaz, claves de catálogo, animaciones y direcciones existentes se conservan.
- El arte actual (006) se mantiene en el juego hasta que cada historia nueva lo sustituya, para que el juego siempre arranque y sea jugable.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Aldeano con el estilo del caballero (Priority: P1)

El jugador ve a sus aldeanos como personajes completos, con cabeza, pelo, túnica, brazos, piernas y calzado, con volumen, materiales y luz iguales a los del caballero de muestra. Se mueven y trabajan con las mismas animaciones de ahora (reposo, caminar, talar, recoger bayas, picar, construir, cultivar y caminar con cada tipo de carga) en las 8 direcciones, y su color de equipo sigue identificando al jugador.

**Why this priority**: Es la unidad que más se ve y la prueba del estilo. Si Noe no lo aprueba, el resto del arte no debe empezar.

**Independent Test**: Revisar la hoja de muestra incluida en el PR (aldeano en varias direcciones y animaciones junto al caballero) y abrir la partida para comprobar que cada acción muestra su animación.

**Acceptance Scenarios**:

1. **Given** la hoja de muestra, **When** Noe la compara con el caballero, **Then** el aldeano comparte su calidad (volumen, biseles, materiales, luz principal y de contorno) y no parece hecho de cajas ni de formas planas.
2. **Given** un aldeano en cualquier animación y dirección, **When** se muestra, **Then** se ven cabeza, pelo, túnica, brazos, piernas y calzado completos, sin recortes en el borde de la celda.
3. **Given** cada animación que el juego usa hoy (reposo, caminar, talar, bayas, picar, construir, cultivar y caminar con cada carga) en las 8 direcciones, **When** la unidad ejecuta la acción, **Then** existe su sprite con la misma clave de catálogo y el juego lo reproduce sin cambios de comportamiento.
4. **Given** dos jugadores, **When** se ven sus aldeanos, **Then** el color de equipo aparece en las zonas marcadas por la máscara y los distingue.
5. **Given** que Noe no ha aprobado el aldeano, **When** se planifica el trabajo, **Then** no se empieza ninguna otra historia.

---

### User Story 2 - Edificios con el estilo del caballero (Priority: P1)

El jugador ve centro urbano, casa, aserradero, molino, campamento de minería y granja como modelos con volumen y materiales, ocupando exactamente su huella, con sus etapas de obra y sus estados (por ejemplo, granja sembrada → creciendo → lista → agotada), y con color de equipo.

**Why this priority**: Son lo más grande del mapa; hoy aparecen recortados por el borde.

**Independent Test**: Colocar y construir cada edificio y comprobar huella, etapas y estados; revisar la imagen de cada uno.

**Acceptance Scenarios**:

1. **Given** un edificio completado, **When** se dibuja, **Then** ocupa exactamente su huella en casillas, no invade vecinas y no queda recortado.
2. **Given** una obra en curso, **When** su progreso cruza un umbral, **Then** se muestra la etapa de obra correspondiente y, al terminar, el modelo final.
3. **Given** la granja, **When** cambia de estado, **Then** cada estado tiene su aspecto propio.
4. **Given** edificios de dos jugadores, **When** se miran, **Then** el color de equipo los distingue.

---

### User Story 3 - Terreno y recursos con el estilo del caballero (Priority: P2)

El jugador ve hierba, tierra, agua con orilla, árboles (con tocón al agotarse), arbustos de bayas, oro y piedra con el mismo estilo, y sus etapas de agotamiento se distinguen de un vistazo.

**Why this priority**: Completa la coherencia visual, pero el mapa ya es legible con el arte actual.

**Independent Test**: Abrir el mapa, agotar recursos y comprobar que cada etapa se distingue; revisar que el terreno encaja sin huecos.

**Acceptance Scenarios**:

1. **Given** un árbol, un arbusto, una mina de oro y una de piedra, **When** se miran a zoom normal, **Then** se distinguen entre sí sin leer texto y no aparecen recortados.
2. **Given** un recurso que cruza un umbral de agotamiento, **When** se dibuja, **Then** pasa a su etapa siguiente (árbol → tocón, lleno → medio → vacío).
3. **Given** terrenos contiguos, **When** se muestran, **Then** las casillas encajan sin huecos ni bordes duros.

---

### User Story 4 - Efectos e iconos con el estilo del caballero (Priority: P2)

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

**Independent Test**: Lanzar la regeneración y comprobar que abre un PR con arte idéntico al existente si nada cambió.

**Acceptance Scenarios**:

1. **Given** todo el arte aprobado, **When** Noe lanza la regeneración, **Then** se abre un PR con el arte regenerado.
2. **Given** arte aún sin aprobar, **When** se intenta activar, **Then** no se activa.
3. **Given** que los archivos de flujos de trabajo no pueden ser subidos por el bot, **When** llegue esta historia, **Then** se avisa a Noe para que los suba.

---

### Edge Cases

- ¿Y si Blender no se puede ejecutar? La tarea queda pendiente y se avisa al principio del resumen; nunca se sustituye por dibujo 2D ni por código sin ejecutar.
- ¿Y si un fotograma sale recortado, vacío, flotando o incompleto? Se corrige antes de abrir el PR.
- ¿Y si Noe no aprueba el aldeano? No se avanza a otras historias hasta que lo haga.
- ¿Y si regenerar produce un resultado distinto con los mismos datos? Es un fallo: el resultado debe ser idéntico.
- ¿Y si el peso del arte hace crecer la versión web? Debe seguir por debajo de 60 MB.
- ¿Qué pasa con las claves de catálogo usadas por partidas o escenas? Se conservan para que nada deje de encontrar su sprite.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Todo sprite nuevo DEBE salir de ejecutar Blender sobre modelos creados por código; no se admite sustituirlo por dibujo 2D ni por código sin ejecutar.
- **FR-002**: El aldeano DEBE estar completo (cabeza, pelo, túnica, brazos, piernas, calzado) y reproducir las técnicas del caballero de muestra: piezas con bisel, materiales, luz principal y de contorno y articulaciones para animar.
- **FR-003**: El aldeano DEBE conservar las animaciones, direcciones y claves de catálogo actuales (reposo, caminar, talar, bayas, picar, construir, cultivar y caminar con cada carga, en 8 direcciones) con máscara de color de equipo.
- **FR-004**: El PR de la historia 1 DEBE incluir una hoja de muestra (imagen) con el aldeano en varias direcciones y animaciones junto al caballero, para validación de Noe.
- **FR-005**: No se DEBE empezar ninguna otra historia hasta que Noe apruebe el aldeano.
- **FR-006**: Los edificios (centro urbano, casa, aserradero, molino, campamento de minería, granja) DEBEN ocupar exactamente su huella y conservar sus etapas de obra y estados.
- **FR-007**: El terreno y los recursos (hierba, tierra, agua con orilla, árbol con tocón, bayas, oro, piedra) DEBEN conservar sus etapas de agotamiento y encajar sin huecos.
- **FR-008**: Los efectos, iconos, retratos y marcadores DEBEN regenerarse con el mismo estilo.
- **FR-009**: Cámara, luz, escala y paleta DEBEN ser comunes a todo el arte, definidas en un único lugar compartido.
- **FR-010**: Ningún fotograma DEBE tocar el borde de su celda (salvo el terreno) ni estar vacío; un test automático lo comprueba.
- **FR-011**: Antes de abrir el PR de cada historia se DEBE abrir y revisar cada imagen generada; ninguna pieza recortada, flotando o ausente, y el PR describe lo que se ve.
- **FR-012**: Al completar cada historia se DEBE eliminar el generador 2D (`art/gen_us*.gd`) que sustituye.
- **FR-013**: La simulación NO DEBE cambiar y todos los tests existentes DEBEN seguir pasando.
- **FR-014**: La resolución de la casilla (64×32 o el doble) DEBE decidirse con la hoja de muestra del aldeano, y la decisión se aplica a todo el arte. [NEEDS CLARIFICATION: ¿se mantiene 64×32 o se renderiza al doble para conservar el detalle con zoom? Con 64×32 el aldeano mide unos 40 px y se pierde parte del detalle del caballero]
- **FR-015**: La regeneración manual (historia 5) SOLO DEBE activarse cuando todo el arte de Blender esté aprobado.
- **FR-016**: La generación del arte DEBE ser reproducible: ejecutarla dos veces con los mismos datos da el mismo resultado.
- **FR-017**: El arte DEBE ser propio y registrarse en `CREDITS.md` si procede (Principio I de la constitución).

### Key Entities

- **Modelo**: figura 3D hecha por código (aldeano, edificio, árbol…) con piezas, materiales y articulaciones.
- **Sprite / fotograma**: imagen isométrica obtenida de un modelo para una animación, dirección y etapa concretas, con su clave de catálogo.
- **Hoja de muestra**: imagen comparativa para la aprobación de Noe.
- **Máscara de equipo**: zonas del sprite que toman el color del jugador.
- **Estilo común**: cámara, luz, escala y paleta compartidas por todo el arte.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Noe aprueba el aldeano a partir de la hoja de muestra antes de empezar cualquier otra historia.
- **SC-002**: El 100 % de los sprites nuevos se obtienen ejecutando Blender; 0 sprites sustituidos por dibujo 2D.
- **SC-003**: El 100 % de los fotogramas (salvo terreno) quedan dentro de su celda y ninguno está vacío, comprobado por un test automático.
- **SC-004**: El 100 % de las animaciones, direcciones y claves de catálogo que el juego usa hoy siguen disponibles.
- **SC-005**: Cada edificio ocupa exactamente su huella en el 100 % de los casos.
- **SC-006**: Tras cada historia no queda ningún generador 2D de lo sustituido.
- **SC-007**: Todos los tests existentes siguen pasando y la partida se comporta igual que antes.
- **SC-008**: La versión web pesa menos de 60 MB.
- **SC-009**: Dos generaciones consecutivas con los mismos datos producen imágenes idénticas.

## Assumptions

- Referencia de estilo: `art/reference/` (`knight.py`, `compose.py`, imagen del caballero).
- Los scripts actuales de `art/models/` y `art/build_art.sh` terminan sin error con Blender 4.2.0 pero su resultado no sirve (recortes, aldeanos sin cabeza, colores apagados); se rehacen con el estilo del caballero.
- Unidades y edificios militares (009–010) quedan fuera; usarán este estilo más adelante.
- No se cambian reglas, controles ni interfaz.
- Las historias se entregan en orden de prioridad, una por PR, con el aldeano validado antes de seguir.
- Los archivos de `.github/workflows/` los sube Noe o Claude desde el chat, porque el bot no tiene permiso.
