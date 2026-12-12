---

description: "Lista de tareas de 004-campamentos-recursos"
---

# Tasks: Campamentos de recursos como puntos de depósito

**Input**: documentos de diseño en `/specs/004-campamentos-recursos/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/game-session.md, quickstart.md (y el código de 001–003 ya fusionado)

**Tests**: INCLUIDOS. La constitución (principio III) exige un test headless por cada regla de juego. Cada test se escribe antes de su implementación y debe fallar primero.

**Organization**: tareas agrupadas por historia de usuario (US1, US2, US3) para implementar y probar cada una por separado.

## Formato: `[ID] [P?] [Story] Descripción con ruta`

- **[P]**: se puede ejecutar en paralelo (archivos distintos, sin dependencias pendientes)
- **[Story]**: historia a la que pertenece (US1, US2, US3)
- Referencias `data-model.md accepts` = restricciones canónicas del campo (no se repiten aquí)
- Los commits referencian la tarea (`T004: ...`)
- Antes de abrir el PR: `godot --headless --import` y `godot --headless --script tests/run_tests.gd`

## Convenciones de rutas

Proyecto Godot en la raíz del repo: `data/`, `src/sim/` (lógica pura), `src/ui/` (presentación), `tests/`. Solo se tocan los archivos listados en `plan.md` (Source Code).

---

## Phase 1: Setup

**Purpose**: confirmar la base antes de tocar nada

- [x] T001 Ejecutar `godot --headless --import` y `godot --headless --script tests/run_tests.gd` y confirmar que la base de 001–003 pasa en verde (referencia para FR-012)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: dato `accepts` y su lectura; bloquea todas las historias

**⚠️ CRITICAL**: ninguna historia puede empezar hasta completar esta fase

- [x] T002 [P] Test de validación de `accepts` (array de recursos conocidos `food|wood|gold|stone`, sin repetidos, según data-model.md `accepts`; ausente = no es depósito) y de `accepts(kind)`/`buildable_kinds()` (orden alfabético) en `tests/test_game_data.gd`
- [x] T003 Añadir `accepts` al `town_center` (los cuatro recursos) y las entradas `lumber_camp` (wood), `mill` (food) y `mining_camp` (gold, stone) a `data/buildings.json`: size [2,2], cost {wood:100}, effort 4, max_builders = effort, population 0, buildable true (data-model.md `accepts`; valores provisionales de research.md R6)
- [x] T004 Implementar en `src/sim/game_data.gd`: `accepts(kind) -> Array[String]`, `accepts_type(kind, resource_type) -> bool`, `buildable_kinds() -> Array[String]` (ids alfabéticos) y validación de `accepts` en `_validate_buildings` (data-model.md `accepts`) (depende de T002, T003)

**Checkpoint**: datos cargados y validados; `test_game_data.gd` en verde

---

## Phase 3: User Story 1 - Construir un campamento (Priority: P1) 🎯 MVP

**Goal**: construir los tres campamentos reutilizando las reglas de obra de 003 (FR-001, FR-003, FR-004, FR-009 parcial).

**Independent Test**: con madera suficiente, ordenar un campamento maderero, pasar turnos y comprobar que está terminado; cancelar una obra reembolsa la madera.

### Tests for User Story 1 ⚠️

> Escribir primero; deben FALLAR antes de implementar

- [x] T005 [P] [US1] Tests en `tests/test_construction.gd` para cada campamento: `can_build` ok con madera ≥ 100 y rechazo sin gastar madera (zona ocupada, con recurso, fuera de mapa, madera insuficiente); gasto exacto de 100; progreso N aldeanos = N; terminación y evento `built`; cancelación con reembolso exacto y casillas libres; solape en el mismo turno (el segundo rechazado sin gasto); `max_builders` respetado
- [x] T006 [P] [US1] Test en `tests/test_game_data.gd`: `buildable_kinds()` devuelve `house`, `lumber_camp`, `mill`, `mining_camp` en orden estable y el contrato de `GameSession.buildable_kinds()` coincide

### Implementation for User Story 1

- [x] T007 [US1] Añadir `GameSession.buildable_kinds() -> Array[String]` (solo lectura, delega en `GameData`) en `src/game_session.gd` (depende de T004)
- [x] T008 [US1] Sustituir en `src/ui/hud.gd` (y `src/ui/hud.tscn` si procede) el botón fijo `BUILD_KIND`/`BUILD_NAME` por un botón por cada tipo de `buildable_kinds()` mostrando nombre, coste y desactivado "(sin madera)" sin recursos o con el turno resolviéndose; `build_requested(kind)` emite el tipo pulsado (depende de T007)
- [x] T009 [US1] Verificar en `src/ui/selection_controller.gd` que `start_build(kind)`, la previsualización (`building_size(build_kind)`) y `_place_build` funcionan con cualquier `kind` y ajustar lo que asuma `house` (depende de T008)
- [x] T010 [US1] Dibujar en `src/ui/iso_map_view.gd` cada tipo de edificio terminado y en obra (formas simples propias, colores distintos por tipo; barra de progreso en la obra), sin recursos externos (principio I) (depende de T004)

**Checkpoint**: se puede construir y cancelar cada campamento desde el HUD; T005/T006 en verde

---

## Phase 4: User Story 2 - Depositar en el punto más cercano que acepte el recurso (Priority: P1)

**Goal**: `_depot` elige el edificio terminado más cercano que acepte el tipo de carga (FR-002, FR-005..FR-008, FR-012).

**Independent Test**: con un campamento maderero terminado más cerca del árbol que el centro urbano, el aldeano deposita ahí; con oro no.

### Tests for User Story 2 ⚠️

- [x] T011 [P] [US2] Crear `tests/test_depots.gd` con los escenarios US2: deposita en el campamento más cercano (la madera se suma solo al depositar); carga de oro ignora el maderero; minero acepta oro y piedra; molino acepta comida y no madera; empate → menor id; obra sin terminar no es depósito; carga parcial de otro tipo deposita antes de ir al nuevo recurso; SC-003 (0 depósitos en edificios que no aceptan o en obras); SC-004 (suma depositada = extraída)
- [x] T012 [US2] Tests en `tests/test_depots.gd` de FR-008: sin depósito válido el aldeano conserva carga y orden (no se cancela), reintenta cada turno y deposita en cuanto termina un edificio válido; de FR-012: sin campamentos el resultado es idéntico a 001 (las pruebas de `tests/test_gathering.gd` siguen pasando)

### Implementation for User Story 2

- [x] T013 [US2] Cambiar `TurnResolver._depot(state, data, pos, type)` en `src/sim/turn_resolver.gd`: candidatos = edificios con `complete` y `data.accepts_type(kind, type)`; distancia Chebyshev a la huella, empate menor id (research.md R2, R3); propagar `data: GameData` por `resolve` → `_process_unit` → `_gather_unit` (hoy no lo reciben) y llamar con `u.carry_type` (depende de T004, T011)
- [x] T014 [US2] En `_gather_unit` (`src/sim/turn_resolver.gd`), cuando `_depot` devuelve `null`, conservar carga y orden: salir del bucle con estado de espera en vez de `_cancel(u)` (research.md R4) (depende de T013, T012)

**Checkpoint**: T011/T012 y toda la suite previa en verde; los campamentos ya funcionan como depósitos

---

## Phase 5: User Story 3 - Ciclos de recolección más cortos (Priority: P2)

**Goal**: demostrar y proteger el beneficio medible (SC-001, SC-005, SC-007) sin bonificaciones artificiales.

**Independent Test**: ciclo con campamento cerca ≥ 40 % más corto que con el centro urbano a > 10 casillas.

### Tests for User Story 3 ⚠️

- [x] T015 [P] [US3] Tests en `tests/test_depots.gd`: SC-001 (mismo aldeano y recurso a > 10 casillas del centro urbano, turnos por ciclo con campamento ≤ 60 % de los del centro urbano); reservas por turno mayores con campamento; con recurso adyacente al depósito más cercano, un campamento lejano no empeora el ciclo
- [x] T016 [P] [US3] Tests de serialización en `tests/test_serialization.gd` (campamentos terminados y obras ida y vuelta, `to_dict`/`from_dict`) y de determinismo en `tests/test_determinism.gd` (misma semilla y órdenes con campamentos → mismo estado cada turno, SC-005)
- [x] T017 [P] [US3] Test de rendimiento en `tests/test_performance.gd`: turno con varios campamentos y todos los aldeanos activos < 2 s (SC-007)

### Implementation for User Story 3

- [x] T018 [US3] Ejecutar T015–T017 contra la implementación de T013–T014 y corregir en `src/sim/turn_resolver.gd` (o `src/sim/building.gd`/`src/sim/game_state.gd` si falla la serialización) cualquier fallo, sin bonificaciones de tasa ni capacidad; si todo pasa sin cambios, marcarla como verificada (depende de T014, T015, T016, T017)

**Checkpoint**: SC-001, SC-005 y SC-007 verificados por tests

---

## Phase 6: Polish & Cross-Cutting Concerns

- [x] T019 [P] Actualizar `specs/004-campamentos-recursos/quickstart.md` si el flujo manual del HUD difiere de lo implementado
- [x] T020 [P] Comprobar `CREDITS.md`: sin recursos externos nuevos (principio I) y que la hoja de ruta (versión 0.2, orden 004) en la documentación del repositorio refleja la feature, si existe
- [x] T021 Ejecutar `godot --headless --import` y `godot --headless --script tests/run_tests.gd`, recorrer el manual de `quickstart.md` (SC-006 de forma cualitativa) y marcar las tareas completadas

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)** → **Foundational (Phase 2)** bloquea las historias.
- **US1 (P1)** y **US2 (P1)** dependen solo de la Fase 2; US2 puede ir en paralelo con US1 salvo que sus tests de obra reutilizan la construcción (T011 puede crear obras terminadas directamente en el estado).
- **US3 (P2)** depende de US2 (necesita `_depot` funcionando) y de los datos.
- **Polish** al final.

### Within Each User Story

- Tests primero (deben fallar) → datos/sim → UI.

### Parallel Opportunities

- T002 con T003 (archivos distintos); T005 y T006; T015, T016 y T017; T019 y T020.
- US1 (HUD, vista) y US2 (resolutor) tocan archivos distintos y pueden hacerse en paralelo tras la Fase 2.

## Parallel Example: User Story 2

```bash
Task: "T011 escenarios de depósito en tests/test_depots.gd"
Task: "T015 SC-001 en tests/test_depots.gd"   # tras T014
Task: "T016 serialización/determinismo en tests/test_serialization.gd y tests/test_determinism.gd"
```

## Implementation Strategy

### MVP First (US1 + US2)

1. Fase 1 y 2 (datos y `accepts`).
2. US2 (resolutor): ya hace útil cualquier campamento colocado en tests.
3. US1 (construcción desde el HUD).
4. **PARAR y validar**: suite completa y quickstart manual.

### Incremental Delivery

1. Datos → resolutor → HUD → tests de ciclo/determinismo/rendimiento → pulido.
2. Cada historia deja el juego arrancable (principio V).

## Notes

- Valores provisionales (coste 100 madera, esfuerzo 4) solo en `data/buildings.json`.
- Commits referencian la tarea (`T004: ...`).
