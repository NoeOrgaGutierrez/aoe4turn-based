---

description: "Lista de tareas de 003-casas-poblacion"
---

# Tasks: Casas y límite de población

**Input**: documentos de diseño en `/specs/003-casas-poblacion/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/game-session.md, quickstart.md (y el código de 001 y 002 ya fusionado)

**Tests**: INCLUIDOS. La constitución (principio III) exige un test headless por cada regla de juego. Cada test se escribe antes de su implementación y debe fallar primero.

**Organization**: tareas agrupadas por historia de usuario (US1, US2, US3) para implementar y probar cada una por separado.

## Formato: `[ID] [P?] [Story] Descripción con ruta`

- **[P]**: se puede ejecutar en paralelo (archivos distintos, sin dependencias pendientes)
- **[Story]**: historia a la que pertenece (US1, US2, US3)
- Referencias `data-model.md Entidad.campo` = restricciones canónicas del campo (no se repiten aquí)
- Los commits referencian la tarea (`T004: ...`)
- Antes de abrir el PR: `godot --headless --import` y `godot --headless --script tests/run_tests.gd`

## Convenciones de rutas

Proyecto Godot en la raíz del repo: `data/`, `src/sim/` (lógica pura), `src/ui/` (presentación), `tests/`. Solo se tocan los archivos listados en `plan.md` (Source Code).

---

## Phase 1: Setup

- [x] T001 Comprobar la base: `godot --headless --import` y `godot --headless --script tests/run_tests.gd` pasan en verde con el código de 001/002 antes de empezar; leer `src/sim/building.gd`, `src/sim/order.gd`, `src/sim/turn_resolver.gd`, `src/sim/game_data.gd` y `src/game_session.gd` para respetar su estilo (sin cambios de código)

---

## Phase 2: Foundational (bloquea todas las historias)

**⚠️ CRÍTICO**: ninguna historia empieza hasta terminar esta fase. Datos, validación, estado serializable y cálculo de población.

- [x] T002 [P] Test de datos en `tests/test_game_data.gd`: se cargan `size`, `cost`, `effort`, `population`, `max_builders` y `buildable` de la casa, `population` del centro urbano, `population_cap` e `initial_villagers == 3`; se rechazan datos inválidos (`size` ≤ 0, `buildable` sin `cost` o con recurso desconocido o cantidad ≤ 0, `effort` ≤ 0, `max_builders` ≤ 0, `population` < 0, `population_cap` ≤ 0, `initial_villagers` > población máxima inicial) según `data-model.md buildings.json house.size`, `house.cost`, `house.effort`, `house.max_builders`, `house.population`, `town_center.population`, `game_config.json population_cap` y `game_config.json initial_villagers` (FR-012)
- [x] T003 [P] Actualizar `data/buildings.json` (centro urbano con `population` 5; casa con `size` [2,2], `cost` madera 50, `effort` 6, `population` 5, `max_builders` = `effort`, `buildable` true) y `data/game_config.json` (`population_cap` 200, `initial_villagers` 3); restricciones según `data-model.md` sección Datos (FR-012)
- [x] T004 Implementar en `src/sim/game_data.gd` los accesores (`building_size`, `building_cost`, `build_effort`, `building_population`, `max_builders`, `is_buildable`, `population_cap`) y la validación de los campos nuevos de T002 (IV; depende de T003)
- [x] T005 [P] Test de serialización en `tests/test_serialization.gd`: `to_dict`/`from_dict` conserva `effort`, `progress` y `complete` de un edificio y `type`/`target_building_id` de una orden `build`; un diccionario de 002 sin esos campos se carga con `complete = true` y `target_building_id = -1` (FR-013; ver `data-model.md Building.effort`, `Building.progress`, `Building.complete`, `Order.target_building_id`)
- [x] T006 Añadir a `src/sim/building.gd` los campos `effort`, `progress` y `complete` con `to_dict()/from_dict()` (por defecto `0`, `0`, `true`) y a `src/sim/order.gd` `TYPE_BUILD` y `target_building_id` (por defecto −1) según `data-model.md Building.effort`, `Building.progress`, `Building.complete` y `Order.target_building_id` (II; depende de T004)
- [x] T007 [P] Test en `tests/test_population.gd` (parte cálculo): `Population.current` = unidades vivas + suma de longitudes de todas las colas; `Population.maximum` = min(`population_cap`, suma de `population` de edificios con `complete`); una obra no suma; con 200 de tope, más casas no suben el máximo; el escenario inicial muestra 3/5 (FR-002, SC-004; ver `data-model.md Population`)
- [x] T008 Crear `src/sim/population.gd` con las funciones puras `current(state)` y `maximum(state, data)` según `data-model.md Population` y añadir `GameSession.population() -> Dictionary` (`{current, max}`) en `src/game_session.gd` (II; depende de T006, T007)
- [x] T009 Adaptar los tests existentes a `initial_villagers = 3` y población máxima 5 (`research.md` §8): `tests/test_map_generator.gd` (3 aldeanos), `tests/test_production.gd` y `tests/test_determinism.gd` (los bucles que llenan la cola de 5 aldeanos añaden antes casas terminadas al estado de prueba con un helper común en `tests/base_test.gd` para que el máximo sea suficiente); sin cambiar las reglas de 001/002 (depende de T003)

**Checkpoint**: datos validados, estado de obra serializable y población calculable; tests de datos, serialización y población en verde.

---

## Phase 3: User Story 1 - Ver y respetar el límite de población (P1) 🎯 MVP

**Goal**: el HUD muestra población actual/máxima; con la población al máximo el centro urbano rechaza encargos sin gastar y el botón se desactiva con el motivo.

**Independent Test**: llegar a la población máxima, comprobar que el HUD muestra n/n y que el centro urbano rechaza nuevos encargos.

### Tests de US1 (escribir primero; deben fallar)

- [x] T010 [P] [US1] `tests/test_production.gd` (parte población): `can_queue`/`queue_unit` devuelven `population_cap` cuando `current >= max`, sin descontar recursos y antes de comprobar `no_resources`; encargar sube `current` en 1; cancelar lo baja en 1; lo ya encolado conserva su hueco; el 100% de intentos al máximo se rechaza sin consumo (FR-002, FR-003, SC-002)

### Implementación de US1

- [x] T011 [US1] Modificar `src/sim/building.gd` `can_queue` para devolver `population_cap` según `research.md` §3 (usa `Population` de T008) (FR-003)
- [x] T012 [P] [US1] Modificar `src/ui/hud.gd` y `src/ui/hud.tscn` para mostrar "población actual/máxima" leyendo `GameSession.population()`, refrescado con `state_changed` (FR-001, SC-001)
- [x] T013 [P] [US1] Modificar `src/ui/building_panel.gd` y `src/ui/building_panel.tscn`: botón "Aldeano" desactivado con el texto "Población al máximo – construye casas" cuando `can_queue` devuelve `population_cap` (FR-003)

**Checkpoint**: HUD con población y bloqueo de producción; US1 probada.

---

## Phase 4: User Story 2 - Construir una casa (P1)

**Goal**: un aldeano construye una casa en una zona 2×2 válida pagando madera; tras ⌈E/N⌉ turnos queda terminada y el máximo sube en 5; se puede cancelar la obra.

**Independent Test**: con madera suficiente, ordenar una casa con un aldeano, pasar 6 turnos y comprobar que la casa existe y el máximo sube en 5.

### Tests de US2 (escribir primero; deben fallar)

- [x] T014 [P] [US2] `tests/test_construction.gd` (colocación): `can_build` devuelve `""`, `resolving`, `not_buildable`, `no_resources`, `out_of_bounds`, `blocked` (casilla ocupada, no transitable o con recurso), `unit_in_the_way` y `unreachable`; `order_build` descuenta exactamente el coste, crea la obra de `complete == false` que ocupa las 4 casillas y da orden `build`; un rechazo no cambia el estado ni la madera; dos obras solapadas: la segunda se rechaza sin gasto (FR-004, FR-005, FR-014, SC-005)
- [x] T015 [P] [US2] `tests/test_construction.gd` (progreso y fin): el aldeano camina a una casilla adyacente a la huella y aporta 1 por turno (también en el turno en que llega); con E=6 y N=1 la casa se completa tras 6 resoluciones; al completarse `complete == true`, el máximo sube exactamente en 5 (con tope 200), el aldeano queda inactivo, la orden pasa a `completed` y se emite `built` `{building_id, pos}`; una obra incompleta no suma máximo; obra rodeada espera sin perder progreso ni madera (FR-006, FR-009, SC-003, SC-004)
- [x] T016 [P] [US2] `tests/test_construction.gd` (cancelación y continuidad): `cancel_construction` con `progress == 0` reembolsa el coste exacto, libera las 4 casillas y marca `cancelled` las órdenes; con progreso no reembolsa; sobre un edificio `complete` devuelve `false`; si el constructor recibe otra orden o muere el progreso se conserva y otro aldeano puede continuar la obra; secuencias de construcciones y cancelaciones cuadran las reservas (FR-010, FR-011, SC-005)
- [x] T017 [P] [US2] `tests/test_determinism.gd`: misma semilla y mismas órdenes (con construcciones y cancelaciones) ⇒ mismo estado serializado al final de cada turno; y turno con varias obras y todos los aldeanos activos en < 2 s (añadir el caso a `tests/test_performance.gd`) (FR-014, SC-006, SC-007)

### Implementación de US2

- [x] T018 [US2] Implementar en `src/sim/building.gd` las reglas estáticas de colocar la obra (huella 2×2 desde `origin`, validaciones de `research.md` §5, pago del coste y creación con `effort` copiado de datos según `data-model.md Building.effort`) y de cancelarla (reembolso solo con `progress == 0`, según `research.md` §6) (FR-004, FR-005, FR-010)
- [x] T019 [US2] Implementar en `src/sim/turn_resolver.gd` la orden `build` en `_process_unit` (caminar a una casilla adyacente de `Building.adjacent_cells()`) y el paso `_build` tras mover/recolectar y antes de `_produce` (aportación por aldeano adyacente por id ascendente hasta `max_builders` según `data-model.md house.max_builders`, finalización, órdenes `completed`, evento `built`) según `research.md` §4 (FR-006, FR-009, FR-011, FR-014)
- [x] T020 [US2] Añadir a `src/game_session.gd` `can_build`, `order_build` y `cancel_construction` según `contracts/game-session.md` (bloqueados mientras `is_resolving`; emiten `state_changed`; `order_build` valida con el primer aldeano y devuelve `{ok, reason, building_id}`)
- [x] T021 [P] [US2] Modificar `src/ui/iso_map_view.gd` para dibujar la obra con barra de progreso legible y la casa terminada con formas propias (FR-007; principio I)
- [x] T022 [US2] Modificar `src/ui/selection_controller.gd` para la acción "Construir casa" (coste visible, desactivada sin madera, FR-004), la colocación de la huella 2×2 con la casilla pulsada como esquina superior izquierda, el motivo de rechazo visible y el aviso al construir por encima del tope de población (depende de T020, T021)
- [x] T023 [US2] Permitir seleccionar una obra y cancelarla desde la UI (botón "Cancelar obra" en `src/ui/building_panel.gd` / `.tscn` o equivalente en `src/ui/selection_controller.gd`) llamando a `cancel_construction` (FR-010)

**Checkpoint**: ciclo completo ordenar casa → pasar turnos → máximo +5; US1 y US2 probadas (MVP jugable).

---

## Phase 5: User Story 3 - Construir entre varios aldeanos (P2)

**Goal**: varios aldeanos ayudan en la misma obra; el progreso por turno es la suma, hasta el máximo de constructores.

**Independent Test**: asignar 2 aldeanos a una obra y comprobar que el progreso por turno es el doble que con 1.

### Tests de US3 (escribir primero; deben fallar)

- [x] T024 [P] [US3] `tests/test_construction.gd` (ayuda): `order_help_build` sobre una obra da orden `build` y el aldeano se dirige a ella; con N=2 y E=6 la casa se completa en 3 resoluciones y con N=3 en 2 (⌈E/N⌉, SC-003); motivos `not_a_site` (edificio terminado o inexistente) y `site_full` (≥ `max_builders` aldeanos con orden activa); solo aportan los primeros `max_builders` adyacentes por id; reasignar un constructor conserva el progreso y avanza solo con los que quedan (FR-008, FR-011)

### Implementación de US3

- [x] T025 [US3] Implementar `order_help_build` en `src/game_session.gd` según `contracts/game-session.md` (comprobación `not_a_site` y `site_full`; emite `state_changed`)
- [x] T026 [US3] Modificar `src/ui/selection_controller.gd` para que el clic derecho con aldeanos seleccionados sobre una obra llame a `order_help_build` y muestre el rechazo "obra llena" (FR-008)

**Checkpoint**: las tres historias funcionan; criterios de aceptación del issue cubiertos.

---

## Phase 6: Polish & Cross-Cutting

- [x] T027 [P] Ejecutar `godot --headless --import` y `godot --headless --script tests/run_tests.gd`: todo en verde, incluidos `test_population.gd` y `test_construction.gd`
- [x] T028 Recorrer la comprobación manual de `quickstart.md` (pasos 1–5) y anotar resultados en el PR
- [x] T029 [P] Actualizar `CREDITS.md` solo si se añadió algún recurso externo (el arte de la casa y la barra es propio; principio I)

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (T001)** → **Foundational (T002–T009)** → historias.
- **US1 (P1)** tras Foundational; **US2 (P1)** tras Foundational (independiente de US1, salvo que las dos tocan `building.gd`); **US3 (P2)** tras US2 (usa la obra y el paso `_build`).
- **Polish** tras las historias deseadas.

### Dentro de cada historia

- Tests primero y fallando; luego `src/sim`, luego `GameSession`, luego UI.
- T003 antes de T004; T004 antes de T006; T006 y T007 antes de T008; T003 antes de T009; T008 antes de T011; T018 antes de T019; T019 antes de T020; T020 antes de T022; T020 antes de T025.
- Archivos compartidos, en secuencia: `tests/test_construction.gd` (T014–T016, T024), `tests/test_production.gd` (T009, T010), `src/sim/building.gd` (T006, T011, T018), `src/sim/turn_resolver.gd` (T019), `src/game_session.gd` (T008, T020, T025), `src/ui/selection_controller.gd` (T022, T026), `src/ui/building_panel.gd` (T013, T023), `tests/test_determinism.gd` (T009, T017).

### Oportunidades de paralelismo

- Foundational: T002, T003, T005 y T007 en paralelo.
- US1: T010 en paralelo con T012 y T013 (archivos distintos).
- US2: T014–T017 en paralelo (T014–T016 son funciones `test_*` distintas del mismo archivo: coordinar); T021 en paralelo con T018–T020.

## Parallel Example: Foundational

```text
T002 tests/test_game_data.gd
T003 data/buildings.json + data/game_config.json
T005 tests/test_serialization.gd
T007 tests/test_population.gd
```

## Implementation Strategy

### MVP primero (US1 + US2)

1. Setup + Foundational.
2. US1: HUD y bloqueo de producción. Validar.
3. US2: construir una casa. Validar: ya se puede ampliar el límite (valor central del issue).
4. US3: construir entre varios (P2).
5. Polish y PR de `implement:`.

### Cobertura de criterios de aceptación del issue

| Criterio | Tareas |
|----------|--------|
| HUD con población actual/máxima | T007, T008, T012 |
| Bloqueo de producción al llegar al máximo | T010, T011, T013 |
| Construir casas con madera, varios turnos y progreso visible | T014, T015, T018–T022 |
| Más aldeanos construyen más rápido | T024, T025, T026 |

## Notes

- [P] = archivos distintos, sin dependencias pendientes.
- Marca cada tarea `[x]` al terminarla y haz commit con `Txxx: ...`.
- No cambiar las reglas de 001/002; toda ampliación es compatible con sus guardados (`complete = true` por defecto).
