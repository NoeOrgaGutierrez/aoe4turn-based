# Tasks: Apartado gráfico (sprites isométricos y animaciones)

**Input**: Documentos de diseño en `specs/006-apartado-grafico/` (spec.md, plan.md, research.md, data-model.md, contracts/art-pipeline.md, quickstart.md)

**Prerequisitos**: plan.md, spec.md. Specs 001–005 fusionadas. `src/sim/` y `GameSession` NO se modifican (FR-033); los tests de 001–005 no se tocan (SC-011).

**Tests**: obligatorios para la lógica de presentación (constitución III, plan.md): `tests/test_visual_state.gd`, `tests/test_art_catalog.gd`, `tests/test_turn_animation.gd`, `tests/test_art_determinism.gd`. Lo puramente visual se valida con `quickstart.md`.

**Organización**: por historia de usuario. Orden de entrega: US1 → US2 → US3 (las tres P1) → US4 → US5 (P2) → US6 (P3). Las tareas de arte (`art/`) requieren Blender solo al regenerar; el juego y el CI usan los PNG versionados.

## Formato: `[ID] [P?] [Story] Descripción con ruta`

- **[P]**: paralelizable (archivos distintos, sin dependencias pendientes)
- **[Story]**: historia a la que pertenece (US1…US6)
- Las tareas que implementan campos restringidos citan `data-model.md` y su `Entidad.campo`.

---

## Phase 1: Setup

**Propósito**: esqueleto de la herramienta de arte y de los tests.

- [x] T001 Crear la estructura `art/` (`art/build_art.sh` con argumento opcional de modelo, `art/common.py`, `art/models/`, `art/BLENDER_VERSION`) y `assets/art/` según `contracts/art-pipeline.md`
- [x] T002 [P] Crear los esqueletos `tests/test_visual_state.gd`, `tests/test_art_catalog.gd`, `tests/test_turn_animation.gd` y `tests/test_art_determinism.gd` (`extends BaseTest`, patrón de `tests/test_farms.gd`; el runner los descubre solo)

---

## Phase 2: Foundational (bloquea todas las historias)

**Propósito**: cámara/luz/paleta comunes, catálogo, animador, color de equipo y datos de estados visuales.

**⚠️ CRÍTICO**: ninguna historia puede empezar hasta completar esta fase.

- [x] T003 Implementar en `art/common.py` la cámara ortográfica (inclinación 60°, giro 45°), la escala común (px por metro, render a 2× y reducción a 64×32), luz principal + contorno, paleta y la utilidad de render de hoja + máscara de equipo + escritura de entrada en `assets/art/catalog.json` con render determinista (semilla y versión fijadas) (FR-001/002/003/007)
- [x] T004 Implementar `art/build_art.sh [modelo]`: regenera todos los modelos de `art/models/` o solo el indicado, sin red, comprobando `art/BLENDER_VERSION` (FR-003)
- [x] T005 [P] Crear `data/visual_states.json` con `resource_stages`, `build_stages` (por defecto `[0.34, 0.67]`), `farm_stages` y `turn_animation` `{normal:1.5, fast:0.5, skip:0.0}` (citando `data-model.md` `VisualStateRules.resource_stages`, `VisualStateRules.build_stages`, `VisualStateRules.farm_stages`, `VisualStateRules.turn_animation`)
- [x] T006 [P] Implementar `src/ui/art/visual_state.gd`: función pura `VisualState.stage(...)` para recurso, obra y granja, con la regla de borde determinista (un valor exacto en el umbral pertenece siempre a la etapa de menor progreso / mayor vaciado) y validación de `data/visual_states.json` (`data-model.md` «Regla de borde»)
- [x] T007 [P] Tests en `tests/test_visual_state.gd`: etapas de recurso, de obra (2–3 etapas) y de granja; valores justo en el umbral; umbrales leídos de datos (FR-010/014/018, edge case de umbral)
- [x] T008 [P] Implementar `src/ui/art/art_catalog.gd`: carga `assets/art/catalog.json`, `get_entry(key) -> Dictionary` que falla explícitamente si la clave no existe; valida cada `ArtEntry` (citando `data-model.md` `ArtEntry.key`, `ArtEntry.sheet`, `ArtEntry.frame_size`, `ArtEntry.frames`, `ArtEntry.directions` (1 u 8), `ArtEntry.fps`, `ArtEntry.loop`, `ArtEntry.anchor`; `ArtEntry.mask` opcional)
- [x] T009 [P] Implementar `src/ui/art/team_color.gdshader` (canvas_item, mezcla el color del jugador sobre la máscara; compatible con el renderer de compatibilidad web) y su uso desde `ArtCatalog` (FR-007)
- [x] T010 Implementar `src/ui/art/sprite_animator.gd`: `play(key, direction, speed)` sobre hojas del catálogo (filas = direcciones, columnas = fotogramas), con `loop` y `fps` del catálogo (depende de T008, T009)
- [x] T011 Crear un modelo mínimo de prueba (p. ej. `art/models/grass.py`) con `build(ctx)` y `STATES`, generar su hoja en `assets/art/` y añadir en `tests/test_art_catalog.gd` el test de integridad: toda clave del catálogo tiene PNG existente, `frame_size`/`frames`/`directions` coherentes con la hoja y anclaje dentro del fotograma (depende de T003, T004, T008)

**Checkpoint**: pipeline, catálogo, animador y color de equipo funcionan con un modelo.

---

## Phase 3: User Story 1 - Mapa con terreno y recursos (P1) 🎯 MVP

**Objetivo**: terreno variado con transiciones, recursos con sprite y etapas, orden de profundidad.

**Prueba independiente**: abrir el mapa inicial, agotar parcialmente un recurso y ver el cambio de etapa; misma semilla dos veces → mismas variaciones.

- [x] T012 [P] [US1] Modelos de terreno en `art/models/` (3 hierbas, tierra, agua con orilla y máscaras de transición por vecinos) y su generación en `assets/art/terrain/` (FR-008)
- [x] T013 [P] [US1] Modelos de recursos en `art/models/` (árbol con ≥3 variantes y tocón, arbusto de bayas lleno/medio/vacío, mina de oro y de piedra llena/media/agotada) en `assets/art/resource/` (FR-010/011)
- [x] T014 [US1] Añadir en `src/ui/art/` una función pura de variación determinista por `hash(semilla, x, y)` para hierba y variante de árbol, y tests en `tests/test_art_determinism.gd` (misma semilla → misma distribución en el 100% de casillas) (FR-009, SC-003)
- [x] T015 [US1] Modificar `src/ui/iso_map_view.gd`: sustituir los rombos de `_build_tile_set()` por los tiles de arte (hierba, tierra, agua) con transiciones por máscara de vecinos sobre `TileMapLayer` (depende de T012, T014)
- [x] T016 [US1] Modificar `src/ui/iso_map_view.gd`: dibujar recursos con sprites según `VisualState.stage(...)`, sustituyendo `RESOURCE_COLORS`; el cambio de etapa tras agotar se aplica al terminar la animación del turno (depende de T013, T006)
- [x] T017 [US1] Activar `y_sort_enabled` en `src/ui/iso_map_view.gd` (y en el dibujante de entidades) con origen en la parte inferior de la huella, para que unidades pasando por detrás de árboles se tapen correctamente (FR-012, SC-004)

**Checkpoint**: MVP — el mapa no muestra rombos de terreno ni círculos de recurso.

---

## Phase 4: User Story 2 - Edificios con huella y obra visible (P1)

**Objetivo**: modelos de edificio, etapas de obra, previsualización, indicador de producción, granja.

**Prueba independiente**: colocar cada edificio, avanzar obra, ver estados de la granja e indicador de producción.

- [x] T018 [P] [US2] Modelos de centro urbano (3×3), casa (2×2), aserradero, molino y campamento de minería (2×2) con etapas de obra y animación discreta (humo, bandera, aspas) en `art/models/` → `assets/art/building/` (FR-013/014/017)
- [x] T019 [P] [US2] Modelo de granja con estados sembrada/creciendo/lista/agotada en `art/models/farm.py` (FR-018)
- [x] T020 [US2] Test en `tests/test_art_catalog.gd`: cada edificio de `data/buildings.json` tiene claves de arte para sus etapas y su huella (`size`) coincide con el anclaje/tamaño de la hoja (FR-013, SC-004) (depende de T018, T019)
- [x] T021 [US2] Modificar `src/ui/iso_map_view.gd`: dibujar edificios con sprite anclado a su casilla más baja, etapa por `VisualState.stage(...)` y color de equipo con el shader; animación discreta de los terminados (depende de T018–T019, T010)
- [x] T022 [US2] Modificar `src/ui/iso_map_view.gd` y `src/ui/selection_controller.gd`: previsualización semitransparente del edificio (sprite) en verde si `build_valid` y rojo si no, distinguible del color de equipo (FR-015)
- [x] T023 [US2] Indicador sobre el edificio que produce (icono + barra de progreso) en `src/ui/iso_map_view.gd`, sin tapar unidades (FR-016, FR-028); crea `art/models/icons.py` con el icono de aldeano (T036 lo amplía)

**Checkpoint**: todos los edificios con arte; sin rombos de edificio.

---

## Phase 5: User Story 3 - Aldeanos animados con movimiento fluido (P1)

**Objetivo**: aldeano de 8 direcciones y 8 animaciones, carga visible, animación de turno simultánea con velocidad y salto.

**Prueba independiente**: resolver turno con varias unidades; repetir saltando y comparar estados.

- [x] T024 [P] [US3] Modelo del aldeano en `art/models/villager.py`: 8 direcciones × reposo, caminar, talar, bayas, picar, construir, cultivar y caminar con carga (madera, comida, oro, piedra), con máscara de equipo (FR-019/020)
- [x] T025 [US3] Implementar `src/ui/turn_animator.gd`: cola pura construida desde los eventos de `turn_resolved` (`{unit_id, path_points, action, effects[], popups[]}`), todas las unidades a la vez, velocidad `normal|fast|skip` desde `data/visual_states.json`; rutas de distinta longitud a velocidad constante con tope de duración total (cierra R6); nunca escribe en `GameSession` (FR-021/022/033; `data-model.md` «TurnAnimation»)
- [x] T026 [US3] Tests en `tests/test_turn_animation.gd`: rutas de distinta longitud empiezan a la vez, duración total ≤1,5 s en normal, `skip` termina de inmediato, varias unidades que se cruzan o entran en la misma casilla no producen posiciones inválidas, y el estado de `GameSession` tras animar normal/rápida/saltada es idéntico (FR-034, SC-005/006)
- [x] T027 [US3] Modificar `src/ui/iso_map_view.gd`: sustituir `STEP_TIME`/`_anim` por `TurnAnimator`; dirección y animación del aldeano según movimiento u objetivo, y carga visible al volver a depositar (depende de T024, T025, T010)
- [x] T028 [US3] Control de velocidad (normal, rápida, saltar) en `src/ui/hud.gd`/`hud.tscn` y `src/ui/main.gd`; la preferencia se guarda como configuración de usuario, no en la partida (FR-022)
- [x] T029 [US3] Al cargar una partida, mostrar edificios, recursos y unidades en su estado final sin animación de transición (edge case) en `src/ui/iso_map_view.gd`
- [x] T030 [US3] Efecto breve de polvo al aparecer un aldeano (evento de producción) en `src/ui/iso_map_view.gd` (FR-023)

**Checkpoint**: la resolución del turno es fluida y saltable.

---

## Phase 6: User Story 4 - Respuesta visual a cada acción (P2)

**Objetivo**: selección, resaltado, ruta prevista, marcadores de orden, textos flotantes.

**Prueba independiente**: seleccionar unidad y edificio, dar cada tipo de orden, depositar recursos.

- [x] T031 [P] [US4] Modelos en `art/models/ui_world.py`: elipse de selección (máscara de equipo), resaltado, marcador de casilla, marcadores de orden (mover, recolectar, construir) y bandera del punto de reunión, con animación (FR-024/026)
- [x] T032 [US4] Modificar `src/ui/iso_map_view.gd`: elipse de selección con color del jugador, resaltado bajo el ratón y casilla marcada (FR-024)
- [x] T033 [US4] Modificar `src/ui/selection_controller.gd` e `iso_map_view.gd`: ruta prevista y casilla final de este turno al dar una orden de movimiento (`set_preview`) (FR-025)
- [x] T034 [US4] Modificar `src/ui/selection_controller.gd`: marcador animado por tipo de orden que se elimina solo (FR-026)
- [x] T035 [US4] Textos flotantes de depósito con cantidad, nombre e icono del recurso, sustituyendo `_popups` actuales en `src/ui/iso_map_view.gd` (FR-027)

---

## Phase 7: User Story 5 - Interfaz con iconos y estilo coherente (P2)

**Objetivo**: barra superior, panel de selección y animaciones de UI con estilo propio.

**Prueba independiente**: jugar turnos mirando solo la interfaz.

- [x] T036 [P] [US5] Iconos de 4 recursos y población, retratos (aldeano y edificios), iconos de botones y paneles de madera/piedra en `art/models/icons.py` → `assets/art/ui/` (FR-030/031/032)
- [x] T037 [US5] `Theme` del juego en `assets/ui/theme.tres` con paneles y botones de estilo coherente y aplicarlo en `src/ui/hud.tscn` y `src/ui/building_panel.tscn` (FR-032)
- [x] T038 [US5] Modificar `src/ui/hud.gd`: iconos de recursos, población actual/máximo con aviso visual al llegar al máximo y destacado breve del recurso que cambia (FR-030)
- [x] T039 [US5] Modificar `src/ui/building_panel.gd`: retrato, nombre, estado (vida o carga) y botones con icono y coste para aldeano, casa, campamentos, granja, punto de reunión y cancelar (FR-031)
- [x] T040 [US5] `Tween`s breves de aparición de paneles y botón pulsado, sin retrasar la acción (FR-032)

---

## Phase 8: User Story 6 - Efectos, regeneración y rendimiento (P3)

**Objetivo**: efectos, flujo manual de regeneración, guía y rendimiento.

**Prueba independiente**: regenerar dos veces y comparar; medir fps y tamaño web.

- [x] T041 [P] [US6] Efectos de polvo, astillas y chispas en `art/models/effects.py` y su reproducción en `src/ui/iso_map_view.gd` al construir, talar y picar, reducibles en web (FR-029)
- [ ] T042 [P] [US6] (borrador listo en `art/art-regenerate.yml.pendiente`: falta moverlo a `.github/workflows/art-regenerate.yml`, el bot no tiene permiso `workflows`) Crear `.github/workflows/art-regenerate.yml` (`workflow_dispatch`: instala Blender, ejecuta `art/build_art.sh`, abre un PR `chore:` con los cambios de `assets/art/`) (FR-005)
- [x] T043 [P] [US6] Escribir `docs/ART.md`: cómo añadir un modelo (script, estados, catálogo, uso en `src/ui`, test de integridad) (FR-006, SC-010)
- [x] T044 [US6] Comprobación de reproducibilidad: script que ejecuta `art/build_art.sh` dos veces y compara hashes de PNG; documentarlo en `docs/ART.md` y usarlo en el workflow de T042 (FR-003, SC-009)
- [x] T045 [US6] Añadir a `CREDITS.md` el arte propio generado con Blender (herramienta, sin heredar su licencia) (FR-035)

---

## Phase 9: Polish & transversal

- [ ] T046 Medir fps (60 escritorio / ≥30 web) con el mapa inicial y la animación de turno, y el tamaño del build web (<60 MB); ajustar atlas y efectos (SC-007/008)
- [ ] T047 Captura del mapa inicial: comprobar que no queda ninguna forma provisional (rombos o círculos) en `src/ui/` (SC-001); eliminar el código de dibujo provisional sobrante de `iso_map_view.gd`
- [ ] T048 Ejecutar `godot --headless --import` y `godot --headless --script tests/run_tests.gd`: todos pasan, incluidos los de 001–005 sin modificar (SC-011); recorrer `quickstart.md`
- [ ] T049 [P] Actualizar `docs/WORKFLOW.md`/README si procede y marcar las tareas completadas

---

## Dependencias y orden de ejecución

- Setup → Foundational → US1 → US2 → US3 (P1; US2 y US3 reutilizan el sprite/orden de profundidad de US1) → US4 → US5 → US6 → Polish.
- US4 depende de US3 (`TurnAnimator` para textos y marcadores); US5 es casi independiente y puede ir en paralelo con US4.
- T012/T013, T018/T019, T024, T031 y T036 (modelos de arte) son paralelizables entre sí tras T003–T004.

## Ejemplo de paralelo (US1)

```text
T012 terreno  ‖  T013 recursos  ‖  T014 variación determinista
→ T015 → T016 → T017
```

## Estrategia

- **MVP**: Setup + Foundational + US1 (mapa con arte propio y orden de profundidad).
- Entrega incremental por historia; cada fase deja el juego arrancable (constitución V).
