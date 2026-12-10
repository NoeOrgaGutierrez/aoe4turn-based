---

description: "Lista de tareas de 001-escenario-inicial"
---

# Tasks: Escenario inicial y recolección básica

**Input**: documentos de diseño en `/specs/001-escenario-inicial/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/game-session.md, quickstart.md

**Tests**: INCLUIDOS. La constitución (principio III) exige un test headless por cada regla de juego. Cada test se escribe antes de su implementación y debe fallar primero.

**Organization**: tareas agrupadas por historia de usuario (US1, US2, US3) para implementar y probar cada una por separado.

## Formato: `[ID] [P?] [Story] Descripción con ruta`

- **[P]**: se puede ejecutar en paralelo (archivos distintos, sin dependencias pendientes)
- **[Story]**: historia a la que pertenece (US1, US2, US3)
- Referencias `data-model.md Entidad.campo` = restricciones canónicas del campo (no se repiten aquí)
- Los commits referencian la tarea (`T004: ...`)

## Convenciones de rutas

Proyecto Godot en la raíz del repo: `project.godot`, `data/`, `src/sim/` (lógica pura), `src/ui/` (presentación), `tests/`.

---

## Phase 1: Setup

- [x] T001 Crear `project.godot` (Godot 4.7, escena principal `src/ui/main.tscn`, renderer compatible con web) y la estructura de carpetas `data/`, `src/sim/`, `src/ui/`, `tests/` (con `.gdkeep` donde queden vacías)
- [x] T002 [P] Crear el runner de tests `tests/run_tests.gd` (`extends SceneTree`): descubre `tests/test_*.gd`, ejecuta los métodos `test_*`, imprime resultados y sale con código ≠ 0 si falla alguno; ver `research.md` (Framework de tests)
- [x] T003 [P] Crear los datos en `data/units.json` (aldeano: movimiento 4, capacidad 10, tasa 5 por tipo), `data/resources.json` (cantidades: árbol 100, arbusto 100, mina 800), `data/buildings.json` (centro urbano 3×3) y `data/game_config.json` (mapa 64×64, 6 aldeanos, reservas 200); valores según Assumptions y Clarifications de `spec.md`
- [x] T004 [P] Crear `CREDITS.md` en la raíz indicando que el arte provisional es propio/generado por código (principio I)
- [x] T005 Verificar que `godot --headless --import` y `godot --headless --script tests/run_tests.gd` funcionan con 0 tests (el paso de tests de `.github/workflows/ci.yml` ya lo añadió el PR #12, fusionado: corre cuando existen `project.godot` y `tests/run_tests.gd`, y el runner debe salir con código ≠ 0 si falla algún test; hallazgo C1 resuelto, principio III)

---

## Phase 2: Foundational (bloquea todas las historias)

**⚠️ CRÍTICO**: ninguna historia empieza hasta terminar esta fase.

- [x] T006 [P] Test de carga de datos en `tests/test_game_data.gd`: los JSON de `data/` se cargan y exponen movimiento, capacidad, tasas, cantidades y tamaño del centro urbano (FR-010)
- [x] T007 Implementar `src/sim/game_data.gd`: carga y valida los JSON de `data/` con tipado estático (IV)
- [x] T008 [P] Implementar `src/sim/resource_node.gd` con `to_dict()/from_dict()`; campos y validación según `data-model.md ResourceNode.type` y `ResourceNode.remaining`
- [x] T009 [P] Implementar `src/sim/building.gd` con `to_dict()/from_dict()`; ver `data-model.md Building.size` y adyacencia de depósito (8 vecinas del borde)
- [x] T010 [P] Implementar `src/sim/order.gd` con `to_dict()/from_dict()`; ver `data-model.md Order.type` y `Order.status`
- [x] T011 [P] Implementar `src/sim/unit.gd` con `to_dict()/from_dict()`; parámetros y estados según `data-model.md Unit.move_per_turn`, `Unit.carry_capacity`, `Unit.gather_rate`, `Unit.carry_type`, `Unit.carry_amount` y `Unit.state`
- [x] T012 Implementar `src/sim/game_map.gd`: tamaño, terreno (`data-model.md GameMap.terrain`), ocupación derivada y consulta de casilla transitable; `to_dict()/from_dict()`
- [x] T013 Implementar `src/sim/game_state.gd`: `turn`, `seed`, `map`, `player` (`data-model.md Player.stocks`), `next_id`; `to_dict()/from_dict()` (principio II)
- [x] T014 [P] Test de serialización en `tests/test_serialization.gd`: `GameState.from_dict(state.to_dict())` reproduce un estado idéntico (principio II)
- [x] T015 Esqueleto de la fachada `src/game_session.gd` con las señales (`state_changed`, `turn_resolved`, `turn_started`) y las propiedades `state` e `is_resolving` según `contracts/game-session.md`

**Checkpoint**: modelo de datos y datos cargables; tests de serialización en verde.

---

## Phase 3: User Story 1 - Empezar una partida (P1) 🎯 MVP

**Goal**: iniciar una partida y ver mapa isométrico, centro urbano, 6 aldeanos, recursos, HUD con turno y reservas, y cámara con zoom.

**Independent Test**: ejecutar la escena principal: aparecen el mapa, el centro urbano, los aldeanos, los recursos y el panel; la cámara se mueve dentro de los límites.

### Tests de US1

- [x] T016 [P] [US1] Test en `tests/test_map_generator.gd`: con varias semillas el mapa es 64×64, hay centro urbano con 6 aldeanos en casillas libres adyacentes (FR-002), y a ≤10 casillas del borde del centro hay un bosque (≥8 árboles contiguos, contigüidad de 8 vecinos: las diagonales cuentan), bayas (≥5), mina de oro y mina de piedra (FR-001, FR-003); reservas iniciales 200 (acceptance 1–3)
- [x] T017 [P] [US1] Test en `tests/test_map_generator.gd`: misma semilla ⇒ mismo mapa (SC-004, FR-016)

### Implementación de US1

- [x] T018 [US1] Implementar `src/sim/map_generator.gd`: generación con `RandomNumberGenerator` sembrado, colocación del centro urbano, 6 aldeanos, recursos garantizados y bosques extra (un bosque = ≥8 árboles conectados por 8 vecinos); valida y reintenta (ver `research.md`, Generación del mapa)
- [x] T019 [US1] Implementar `GameSession.new_game(seed)` en `src/game_session.gd` (turno 1, emite `state_changed` y `turn_started`)
- [x] T020 [P] [US1] Crear `src/ui/iso_map_view.gd`: `TileMapLayer` con `TILE_SHAPE_ISOMETRIC`, conversión con `map_to_local`/`local_to_map`, y dibujo provisional de árboles, bayas, minas, centro urbano y aldeanos (solo lectura del estado)
- [x] T021 [P] [US1] Crear `src/ui/camera_controller.gd`: desplazamiento por arrastre, bordes y teclas, zoom con rueda, límites del mapa (FR-004)
- [x] T022 [P] [US1] Crear `src/ui/hud.tscn` y `src/ui/hud.gd`: turno actual y reservas de comida, madera, oro y piedra (FR-015); botón "Terminar turno" (sin lógica todavía)
- [x] T023 [US1] Crear `src/ui/main.tscn` y `src/ui/main.gd`: instancia `GameSession`, llama a `new_game`, conecta vista, cámara y HUD

**Checkpoint**: US1 jugable y verificable por separado; tests de generación en verde.

---

## Phase 4: User Story 2 - Mover aldeanos y pasar turno (P1)

**Goal**: seleccionar aldeanos, ordenar movimiento, ver la ruta prevista y resolver el turno de forma determinista, sin solapamientos.

**Independent Test**: ordenar a un aldeano ir a una casilla lejana y pasar turnos; avanza como máximo 4 por turno hasta llegar.

### Tests de US2

- [x] T024 [P] [US2] Test en `tests/test_pathfinder.gd`: A* de 8 direcciones con coste 1 por diagonal, sin cortar esquinas entre dos bloqueos, desempates deterministas, casilla libre más cercana (empate: menor y, luego x), y "sin ruta" (acceptance 5, edge cases)
- [x] T025 [P] [US2] Test en `tests/test_movement.gd`: máximo de 4 pasos por turno, continuación automática en turnos siguientes y turno +1 (acceptance 3–4, FR-008, FR-009)
- [x] T026 [P] [US2] Test en `tests/test_movement.gd`: conflicto por casilla (gana id menor, el otro se redirige), órdenes grupales terminan en casillas distintas y nunca dos unidades en la misma casilla durante 100 turnos aleatorios (FR-014, SC-005, acceptance 6)
- [x] T027 [P] [US2] Test en `tests/test_movement.gd`: destino no transitable se redirige; sin ruta cancela la orden y deja `IDLE`; terminar turno sin órdenes avanza el turno
- [x] T028 [P] [US2] Test en `tests/test_determinism.gd`: misma semilla y mismas órdenes ⇒ mismo estado al final de cada turno (SC-004, FR-016)
- [x] T029 [P] [US2] Test en `tests/test_movement.gd`: con `is_resolving`, `end_turn` y `order_move` se ignoran sin mensaje ni cambio de estado, y `preview_path` no cambia el estado (`contracts/game-session.md`, Clarifications de `spec.md`)

### Implementación de US2

- [x] T030 [US2] Implementar `src/sim/pathfinder.gd` (A* propio según `research.md`, Pathfinding; incluye búsqueda de casilla libre más cercana)
- [x] T031 [US2] Implementar `src/sim/turn_resolver.gd` para movimiento: aldeanos por id, hasta `move_per_turn` pasos, reserva de casillas, redirección, persistencia de órdenes, eventos `moved` (ver `research.md`, Resolución de turno)
- [x] T032 [US2] Implementar `order_move`, `preview_path` y `end_turn` en `src/game_session.gd` (flag `is_resolving`, señales `turn_resolved` y `turn_started`; órdenes durante resolución ignoradas)
- [x] T033 [P] [US2] Crear `src/ui/selection_controller.gd`: clic y arrastre para seleccionar/deseleccionar, clic derecho para ordenar, resaltado e información de la unidad (FR-005, FR-006)
- [x] T034 [US2] Mostrar en `src/ui/iso_map_view.gd` la ruta prevista y los turnos estimados (FR-007), y animar eventos `moved` (< 2 s, SC-003)
- [x] T035 [US2] Conectar el botón "Terminar turno" del HUD en `src/ui/hud.gd`/`src/ui/main.gd` y bloquear la interfaz (cursor de espera) mientras `is_resolving`

**Checkpoint**: US1 y US2 funcionan; tests de movimiento y determinismo en verde.

---

## Phase 5: User Story 3 - Recolectar recursos (P2)

**Goal**: ordenar recolectar; el aldeano extrae, vuelve al centro urbano, deposita y repite hasta agotar el recurso.

**Independent Test**: ordenar a un aldeano recolectar madera y pasar turnos; suben las reservas de madera y el árbol pierde cantidad.

### Tests de US3

- [ ] T036 [P] [US3] Test en `tests/test_gathering.gd`: extracción por turno = min(tasa, hueco de carga, restante); la cantidad del recurso baja lo mismo que gana el aldeano (acceptance 2 y 4)
- [ ] T037 [P] [US3] Test en `tests/test_gathering.gd`: carga llena ⇒ vuelve al centro urbano, deposita en el tipo correcto y regresa; las reservas solo cambian al depositar (acceptance 3, FR-011, FR-012)
- [ ] T038 [P] [US3] Test en `tests/test_gathering.gd`: llegada con movimiento sobrante recolecta/deposita en el mismo turno (acceptance 7)
- [ ] T039 [P] [US3] Test en `tests/test_gathering.gd`: recurso agotado desaparece y su casilla es transitable; el aldeano pasa al más cercano del mismo tipo (empate: menor y, luego x) o deposita y queda `IDLE`; varios aldeanos no extraen lo que ya no queda (acceptance 5, FR-013)
- [ ] T040 [P] [US3] Test en `tests/test_gathering.gd`: carga parcial con nueva orden de otro tipo ⇒ deposita primero; un solo tipo de carga a la vez (acceptance 6); varios aldeanos del mismo recurso esperan si no hay casillas adyacentes libres; con `is_resolving`, `order_gather` se ignora sin mensaje ni cambio de estado
- [ ] T041 [P] [US3] Test en `tests/test_gathering.gd`: tras 10 turnos con 6 aldeanos recolectando, lo depositado más lo transportado coincide exactamente con lo extraído (SC-002)

### Implementación de US3

- [ ] T042 [US3] Ampliar `src/sim/turn_resolver.gd` con el ciclo `GATHERING`/`RETURNING`/`DEPOSITING`, agotamiento y búsqueda del siguiente recurso; eventos `gathered`, `deposited`, `depleted`
- [ ] T043 [US3] Implementar `order_gather` en `src/game_session.gd` (con depósito previo si cambia de tipo con carga parcial)
- [ ] T044 [P] [US3] Ampliar `src/ui/selection_controller.gd`: clic derecho sobre un recurso emite `order_gather` y muestra el destino (acceptance 1)
- [ ] T045 [P] [US3] Ampliar `src/ui/iso_map_view.gd` y `src/ui/hud.gd`: mostrar carga del aldeano seleccionado, retirar nodos agotados y animar eventos `gathered`/`deposited`/`depleted`

**Checkpoint**: las tres historias completas; el bucle ordenar → pasar turno → ver crecer reservas funciona.

---

## Phase 6: Polish & cross-cutting

- [ ] T046 [P] Ejecutar el escenario de `quickstart.md` y corregir diferencias en el documento o el código
- [ ] T047 [P] Medir SC-003 (resolución + animaciones < 2 s) y registrar el resultado en `quickstart.md`
- [ ] T048 [P] Actualizar `README.md` con cómo ejecutar el juego y los tests
- [ ] T049 Comprobar el principio II: ningún archivo de `src/sim/` referencia nodos ni escenas (búsqueda por `extends Node`, `preload("res://src/ui`, etc.)
- [ ] T051 [P] Prueba de usabilidad informal de SC-001: una persona que no conoce el juego inicia una partida y logra que sus 6 aldeanos recolecten dentro del tiempo de SC-001; registrar el resultado en `quickstart.md`
- [ ] T050 Ejecutar `godot --headless --import` y `godot --headless --script tests/run_tests.gd` completos antes de abrir el PR

---

## Dependencias y orden

- **Setup (F1)** → **Foundational (F2)** → historias.
- **US1 (P1)** depende solo de F2. **US2 (P1)** depende de F2 y reutiliza el estado generado en US1 (`new_game`). **US3 (P2)** depende de US2 (movimiento, pathfinder, resolver).
- Dentro de cada historia: tests (deben fallar) → modelo/lógica → fachada → UI.
- T031 y T042 modifican el mismo archivo (`turn_resolver.gd`): secuenciales. Igual `game_session.gd` (T015, T019, T032, T043) y `iso_map_view.gd` (T020, T034, T045).

## Ejemplos de paralelismo

- F1: T002, T003 y T004 a la vez.
- F2: T008, T009, T010 y T011 a la vez; T006 y T014 en paralelo con ellos.
- US1: T016/T017 juntos; T020, T021 y T022 a la vez tras T019.
- US2: T024–T029 juntos (tests); T033 en paralelo con T030–T032.
- US3: T036–T041 juntos (tests); T044 y T045 a la vez.

## Estrategia de implementación

1. **MVP**: F1 + F2 + US1 (partida visible y cámara). Es la porción mínima que arranca y se puede probar.
2. Añadir US2 (turnos y movimiento): primer bucle de órdenes.
3. Añadir US3 (recolección): cierra el bucle jugable.
4. Polish y PR a `develop` con CI en verde. Cada fase deja el juego arrancable (principio V).
