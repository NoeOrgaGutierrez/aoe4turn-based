# Tasks: Movimiento libre de unidades

**Input**: `specs/165-movimiento-libre-unidades/` (plan.md, spec.md, research.md, data-model.md, contracts/movement-api.md, quickstart.md)

**Tests**: obligatorios (principio III): cada regla lleva su test en `tests/`. Se ejecutan con `godot --headless --import` y `godot --headless --script tests/run_tests.gd`.

**Organización**: tareas por historia de usuario. Cada historia es un PR `implement:` independiente (spec, «Assumptions»): US1 → US2 → US3 → US4. El juego debe arrancar tras cada PR (principio V).

## Formato: `[ID] [P?] [Story] Descripción con ruta`

- **[P]**: paralelizable (archivos distintos, sin dependencias pendientes)

---

## Phase 1: Setup (datos y enmienda)

- [x] T001 Enmendar `.specify/memory/constitution.md`: sustituir la parte final de la restricción «Mapa» según el texto de `plan.md` («Enmienda propuesta»), subir a versión 1.1.0 y `Last Amended` (FR-020). Va en el PR de la US1
- [x] T002 [P] Datos de unidades en `data/units.json`: `Unit.move_per_turn`, `Unit.radius` y `Unit.reach` según data-model.md (aldeano 4.0, explorador 8.0; radius 0.2, reach 0.6)
- [x] T003 [P] Datos globales en `data/game_config.json`: `nav_subdivision` 4, `obstacle_inset` 0.25, `resource_radius` 0.3 (data-model «Configuración»)
- [x] T004 Cargar y exponer `radius(kind)`, `reach(kind)`, `nav_subdivision()`, `obstacle_inset()`, `resource_radius()` en `src/sim/game_data.gd` y validar `radius > 0`, `radius < 0.5`, `reach ≥ radius`, `move_per_turn > 0`, `obstacle_inset ≥ radius` (data-model `Unit`, «Invariante»); cubrirlo en `tests/test_game_data.gd`

---

## Phase 2: Foundational (posición continua)

**⚠️ Bloquea todas las historias**

- [x] T005 `src/sim/unit.gd`: `pos: Vector2` (antes `Vector2i`), `path: Array[Vector2]`, redondeo a 1/1000 tras cada paso (helper `round_pos`), `to_dict`/`from_dict` con pares `[x, y]` (data-model `Unit.pos`, `Unit.path`)
- [x] T006 `src/sim/order.gd`: `target_pos: Vector2` (data-model «Order»); `src/sim/building.gd`: punto de aparición continuo (centro de casilla libre adyacente)
- [x] T007 `src/sim/game_state.gd`: subir la versión de guardado y migrar la anterior (`pos + (0.5, 0.5)`, `path = []`, `order.target_pos + (0.5, 0.5)` en órdenes de mover) (data-model «Guardado», FR-018)
- [x] T008 [P] Adaptar los helpers y fixtures de `tests/base_test.gd` y los tests existentes que construyen unidades con `Vector2i` (`test_movement`, `test_gathering`, `test_construction`, `test_depots`, `test_farms`, `test_production`, `test_rally_point`, `test_scout`, `test_population`, `test_determinism`) para que compilen con `Vector2`

**Checkpoint**: el proyecto compila y los tests existentes pasan con posiciones en centro de casilla.

---

## Phase 3: User Story 1 — Mover una unidad libremente a un punto (P1) 🎯 MVP

**Objetivo**: movimiento continuo en línea recta por distancia real, sin cuadrícula visible. Obstáculos aún como casillas completas (research §10).

**Prueba independiente**: quickstart escenarios 1, 2 y 10.

- [x] T009 [US1] Tests en `tests/test_movement.gd`: destino no alineado (10.37, 5.81) llega con error < 0.1 (SC-001); diagonal y ortogonal de igual longitud consumen el mismo alcance (FR-003); continuar en turnos siguientes (FR-004); destino a distancia exacta = alcance llega ese turno; orden nueva a mitad de movimiento parte de la posición real; mismo estado y semilla ⇒ resultado idéntico (FR-017, SC-005)
- [x] T010 [US1] `src/sim/turn_resolver.gd`: `_move_unit`/`_walk` por longitud de arco (`Order.target_pos` y `Unit.pos` de data-model.md) hasta `move_per_turn`, llegada con `distancia ≤ 0.001`, destino ocupado/no transitable → punto libre alcanzable más cercano (FR-001..005); emitir `moved` con `from`, `to`, `path: Array[Vector2]` (contrato «TurnResolver»)
- [x] T011 [US1] `src/sim/pathfinder.gd`: adaptar `find_path`/`nearest_free` a `Vector2` con obstáculos de casilla completa (se sustituye en US2); adaptar `tests/test_pathfinder.gd`
- [x] T012 [US1] `src/game_session.gd`: `order_move(unit_ids, target: Vector2)` llevando el punto al mapa válido más cercano; `preview_path(unit_id, target)` (contrato «GameSession»)
- [x] T013 [P] [US1] `src/ui/selection_controller.gd`: órdenes con punto continuo (sin redondear a casilla)
- [x] T014 [P] [US1] `src/ui/turn_animator.gd` y `tests/test_turn_animation.gd`: interpolar por longitud de arco sobre `path` continuo, velocidad constante, sin saltos de casilla (FR-013)
- [x] T015 [US1] `src/ui/iso_map_view.gd`: dibujar y seleccionar unidades con posición continua; ocultar toda cuadrícula de movimiento en modo normal (FR-013, SC-008)
- [x] T016 [US1] Comprobación: `godot --headless --import` y `godot --headless --script tests/run_tests.gd` en verde; el juego arranca

**Checkpoint**: PR `implement:` de la US1 (incluye T001).

---

## Phase 4: User Story 2 — Pasar por los huecos entre edificios (P1)

**Objetivo**: navegación fina con obstáculos reales y paso garantizado entre edificios.

**Prueba independiente**: quickstart escenarios 3, 4 y 11 (parte de rendimiento).

- [ ] T017 [US2] Tests nuevos `tests/test_nav_grid.gd`: barrido círculo-rect y círculo-círculo; subcelda libre/ocupada; `sweep_clear`; `nearest_free` (desempate y menor, luego x) (contrato «NavGrid»)
- [ ] T018 [US2] Crear `src/sim/nav_grid.gd` (data-model.md `NavGrid`, `Obstacle.shape`, `Obstacle.owner`): construcción de obstáculos (edificio no transitable = huella reducida `obstacle_inset` por lado; recurso = círculo `resource_radius`; agua = casilla completa; granjas no bloquean), rejilla fina `nav_subdivision`, A* de 8 vecinos con coste euclídeo y desempates por índice, suavizado por barrido de círculo, `find_path`, `nearest_free`, `sweep_clear` (research §2, §3; data-model `Obstacle`, `NavGrid`)
- [ ] T019 [US2] Reconstruir `NavGrid` junto con `GameMap.blocked` en `rebuild_occupancy` y recalcular rutas cacheadas (`u.path`) solo cuando cambian los obstáculos; un edificio nuevo sobre una unidad parada la aparta al punto libre más cercano (`src/sim/game_state.gd`, `src/sim/turn_resolver.gd`)
- [ ] T020 [US2] Sustituir el uso de `pathfinder.gd` por `nav_grid.gd` en `src/sim/turn_resolver.gd` y retirar `src/sim/pathfinder.gd` si queda sin uso; migrar `tests/test_pathfinder.gd` a `test_nav_grid.gd`
- [ ] T021 [US2] Tests en `tests/test_movement.gd`: edificios contiguos ⇒ la ruta pasa entre ellos y es ≥ 30 % más corta que rodear (SC-002, FR-008); destino rodeado ⇒ punto alcanzable más cercano sin bloqueo (FR-009); invariante: ninguna posición dentro de un obstáculo (SC-003)
- [ ] T022 [P] [US2] `tests/test_performance.gd`: A* en mapa 64×64 con decenas de unidades y turno de IA < 2 s (SC-006); si falla, ajustar `nav_subdivision` antes de dar la historia por buena
- [ ] T023 [P] [US2] `src/ui/iso_map_view.gd`: la cuadrícula solo se muestra al colocar un edificio (FR-012); colocación sin cambios de reglas
- [ ] T024 [US2] Comprobación: import + tests en verde; el juego arranca

**Checkpoint**: PR `implement:` de la US2.

---

## Phase 5: User Story 3 — Varias unidades sin superponerse ni bloquearse (P2)

**Objetivo**: colisión circular determinista entre unidades.

**Prueba independiente**: quickstart escenarios 5 y 6.

- [ ] T025 [US3] Tests nuevos `tests/test_collision.gd`: 2 unidades al mismo punto (id menor en el punto, la otra pegada, sin solape); 20 unidades con destino común quietas en < 10 turnos sin solapes (SC-004); cruce en sentido contrario por paso estrecho sin atravesarse y determinista; unidad parada que estorba y hay espacio ⇒ se rodea; unidad rodeada sin salida espera sin bucles
- [ ] T026 [US3] `src/sim/turn_resolver.gd`: procesar en orden de id; avanzar hasta contacto (distancia < 2·`radius`), replanificar una vez con las demás unidades como círculos extra (`extra_circles`), si no hay rodeo esperar; destino ocupado → `nearest_free` en espiral con las demás como obstáculos (FR-006, FR-010, FR-011; research §4)
- [ ] T027 [US3] Verificar las garantías 1–3 del contrato (distancia mínima entre unidades, ningún obstáculo atravesado, determinismo) con un test de propiedad en `tests/test_collision.gd` sobre varias semillas
- [ ] T028 [US3] Comprobación: import + tests en verde; el juego arranca

**Checkpoint**: PR `implement:` de la US3.

---

## Phase 6: User Story 4 — Las acciones existentes siguen funcionando (P2)

**Objetivo**: recolectar, depositar, construir, cultivar, niebla, IA y guardado con posiciones continuas.

**Prueba independiente**: quickstart escenarios 7, 8, 9 y 11.

- [ ] T029 [US4] `src/sim/turn_resolver.gd`: acciones a distancia ≤ `reach` (data-model.md `Unit.reach`) del borde real del objetivo (recurso: círculo; edificio: huella completa); el aldeano camina al punto libre más cercano a ese borde (FR-014; research §5)
- [ ] T030 [US4] Adaptar `tests/test_gathering.gd`, `tests/test_depots.gd`, `tests/test_construction.gd`, `tests/test_farms.gd` y `tests/test_rally_point.gd` a la regla de alcance sin cambiar sus escenarios de aceptación (SC-007, specs 001–005)
- [ ] T031 [P] [US4] `src/sim/vision.gd`: casilla visible si el centro de la casilla está a distancia euclídea ≤ visión desde la posición real; función pura reutilizable por la UI; adaptar `tests/test_vision.gd` y `tests/test_scout.gd` (FR-015; research §6)
- [ ] T032 [P] [US4] Adaptar el movimiento de la IA enemiga a las mismas reglas y comprobar el límite de 2 s en `tests/test_performance.gd` (FR-016, SC-006)
- [ ] T033 [P] [US4] `tests/test_serialization.gd`: guardar/cargar a mitad de camino conserva `pos`, `path` y `target_pos` exactos; cargar un guardado de la versión anterior migra posiciones (FR-018, garantía 4)
- [ ] T034 [US4] Niebla en tiempo real: `src/ui/turn_animator.gd` y `src/ui/iso_map_view.gd` evalúan la función pura de visibilidad (T031) con la posición interpolada y marcan casillas exploradas solo en la capa visual; al acabar la animación coincide con el estado de la simulación (plan, decisión 9). Probar la equivalencia en `tests/test_turn_animation.gd` y `tests/test_vision.gd`
- [ ] T035 [US4] Actualizar `specs/001-escenario-inicial/spec.md` (líneas «id menor por casilla» y «Chebyshev») y revisar `005`, `006` y `007` donde dependan de «id menor por casilla» o «distancia Chebyshev» (FR-019), con una nota de la spec 165
- [ ] T036 [US4] Comprobación: import + tests en verde; el juego arranca

**Checkpoint**: PR `implement:` de la US4.

---

## Phase 7: Polish

- [ ] T037 [P] Ejecutar el quickstart completo (escenarios 1–11 y comprobación visual) y anotar el resultado en la descripción del PR final
- [ ] T038 [P] Revisar `docs/` y `README` por menciones a «8 direcciones»/«casilla a casilla» y actualizarlas

---

## Dependencias y orden

- Setup (T001–T004) → Foundational (T005–T008) → US1 → US2 → US3 → US4 → Polish.
- US2 depende de US1; US3 depende de US1 (y usa `extra_circles` de US2); US4 depende de US2.
- Dentro de cada historia: tests antes o junto con la implementación (principio III).

### Paralelismo

- Setup: T002 ‖ T003. Foundational: T008 en paralelo con T005–T007 una vez fijadas las firmas.
- US1: T013 ‖ T014. US2: T022 ‖ T023. US4: T031 ‖ T032 ‖ T033.

## Estrategia

- **MVP**: Setup + Foundational + US1 (movimiento libre a un punto, con enmienda). Cada historia posterior es un PR que deja el juego jugable.
- Entrega incremental: validar cada PR con `quickstart.md` antes del siguiente.
