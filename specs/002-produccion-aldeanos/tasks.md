---

description: "Lista de tareas de 002-produccion-aldeanos"
---

# Tasks: Producir aldeanos en el centro urbano

**Input**: documentos de diseño en `/specs/002-produccion-aldeanos/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/game-session.md, quickstart.md (y el código de 001 ya fusionado)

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

- [x] T001 Comprobar la base: `godot --headless --import` y `godot --headless --script tests/run_tests.gd` pasan en verde con el código de 001 antes de empezar; leer `src/sim/building.gd`, `src/sim/turn_resolver.gd`, `src/sim/game_data.gd` y `src/game_session.gd` para respetar su estilo (sin cambios de código)

---

## Phase 2: Foundational (bloquea todas las historias)

**⚠️ CRÍTICO**: ninguna historia empieza hasta terminar esta fase. Datos, validación y estado serializable de la cola.

- [x] T002 [P] Test de datos en `tests/test_game_data.gd`: se cargan `unit_cost`, `train_turns`, `queue_capacity` y `can_produce`; se rechazan datos inválidos (coste vacío, recurso desconocido, cantidad ≤ 0, `train_turns` ≤ 0, `queue_capacity` ≤ 0, `produces` con unidad inexistente) según `data-model.md units.json villager.cost`, `villager.train_turns`, `buildings.json town_center.produces` y `town_center.queue_capacity` (FR-011)
- [x] T003 [P] Añadir a `data/units.json` los campos `cost` y `train_turns` del aldeano y a `data/buildings.json` los campos `produces` y `queue_capacity` del centro urbano; valores y restricciones según `data-model.md units.json villager.cost`, `villager.train_turns`, `buildings.json town_center.produces` y `town_center.queue_capacity`
- [x] T004 Implementar en `src/sim/game_data.gd` los accesores `unit_cost(kind)`, `train_turns(kind)`, `queue_capacity(building_kind)`, `can_produce(building_kind, unit_kind)` y la validación de esos campos (IV; depende de T003)
- [x] T005 [P] Test de serialización en `tests/test_serialization.gd`: `to_dict`/`from_dict` conserva `queue` y `rally` de un edificio; un diccionario de 001 sin esos campos se carga con cola vacía y `rally` `{}` (FR-012; ver `data-model.md Building.queue`, `Building.rally`)
- [x] T006 Añadir a `src/sim/building.gd` los campos `queue` y `rally` con `to_dict()/from_dict()` y valores por defecto `[]` y `{}`; estructura según `data-model.md Building.queue`, `Encargo.unit_kind`, `Encargo.cost`, `Encargo.remaining` y `Building.rally` (`rally.pos`, `rally.resource_id`, `rally.resource_type`) (II)

**Checkpoint**: datos validados y estado de cola serializable; tests de datos y serialización en verde.

---

## Phase 3: User Story 1 - Encargar un aldeano (P1) 🎯 MVP

**Goal**: seleccionar el centro urbano, ver el panel con "Aldeano" y su coste, encargar (pago al instante), ver la cola y cancelar con reembolso; botón desactivado sin comida o con la cola llena.

**Independent Test**: seleccionar el centro urbano, pulsar "Aldeano" y comprobar que la comida baja en el coste y que la cola muestra un elemento; cancelar devuelve el coste.

### Tests de US1 (escribir primero; deben fallar)

- [x] T007 [P] [US1] `tests/test_production.gd` (parte encargo): `can_queue` devuelve `""`, `no_resources`, `queue_full`, `resolving`, `not_producible`; `queue_unit` descuenta exactamente el coste y crea el encargo con `remaining = train_turns` (`data-model.md Encargo.remaining`); comida igual al coste deja `food` en 0; encargo rechazado no cambia el estado (FR-003, FR-004)
- [x] T008 [P] [US1] `tests/test_production.gd` (parte cancelación): `cancel_queued` reembolsa el coste pagado exacto (`data-model.md Encargo.cost`); cancelar el primero deja al siguiente con su `remaining` completo; índice inválido o en resolución devuelve `false`; secuencias de encargos y cancelaciones cuadran las reservas (FR-005, SC-002)

### Implementación de US1

- [x] T009 [US1] Implementar en `src/sim/building.gd` las reglas estáticas `can_queue(state, data, building, kind)`, `queue_unit(...)` y `cancel(...)` según `research.md` (Pago, reembolso y validación) y `data-model.md` (Reglas y validaciones) (FR-003, FR-004, FR-005)
- [x] T010 [US1] Añadir a `src/game_session.gd` los métodos `can_queue`, `queue_unit` y `cancel_queued` según `contracts/game-session.md` (bloqueados mientras `is_resolving`; emiten `state_changed`)
- [x] T011 [P] [US1] Crear `src/ui/building_panel.tscn` y `src/ui/building_panel.gd`: botón "Aldeano — N comida" siempre con el coste visible, desactivado con el motivo (sin comida, cola llena, resolviendo), lista de la cola con turnos restantes y botón de cancelar por elemento; solo lee `state` y llama a la fachada (FR-002, FR-004, FR-005)
- [x] T012 [US1] Modificar `src/ui/selection_controller.gd` para seleccionar y deseleccionar el centro urbano con clic (excluyente con la selección de unidades) y `src/ui/iso_map_view.gd` para resaltarlo (FR-001)
- [x] T013 [US1] Instanciar y enlazar el panel en `src/ui/main.tscn` y `src/ui/main.gd`: visible solo con un edificio productor seleccionado y refrescado con `state_changed`

**Checkpoint**: se puede encargar y cancelar desde el panel; US1 probada.

---

## Phase 4: User Story 2 - Aparición del aldeano al pasar turnos (P1)

**Goal**: cada turno resuelto avanza la cola; al completarse el tiempo aparece el aldeano en una casilla libre adyacente, de uno en uno y en orden.

**Independent Test**: con un aldeano en cola, resolver 2 turnos y comprobar que aparece un aldeano nuevo adyacente al centro urbano.

### Tests de US2 (escribir primero; deben fallar)

- [x] T014 [P] [US2] `tests/test_production.gd` (parte aparición): con T=2 no aparece tras 1 resolución y aparece tras 2 en casilla adyacente, libre y transitable (SC-003); cola de varios aparece de uno en uno y en orden; el nacido no actúa en su turno de nacimiento; evento `spawned` `{unit_id, building_id, pos}` (FR-006, FR-013)
- [x] T015 [P] [US2] `tests/test_production.gd` (parte bloqueo): sin casilla libre adyacente no aparece, `remaining` queda en 0 sin perder progreso ni coste y aparece al liberarse una casilla; nunca dos unidades en la misma casilla, ni con una unidad que se mueve a la casilla elegida el mismo turno (FR-008, FR-014)
- [x] T016 [P] [US2] `tests/test_determinism.gd`: misma semilla y mismas órdenes (con encargos y cancelaciones) ⇒ mismo estado serializado al final de cada turno; y turno con cola llena y aldeanos activos en < 2 s (FR-013, SC-005, SC-006)

### Implementación de US2

- [x] T017 [US2] Implementar en `src/sim/turn_resolver.gd` el paso `_produce` tras procesar todas las unidades y antes de avanzar `turn`: decrementa `remaining` del primer encargo (`data-model.md Encargo.remaining`), intenta la aparición cuando llega a 0 y retira el encargo (FR-006, FR-013)
- [x] T018 [US2] Implementar la elección determinista de casilla de aparición en `src/sim/turn_resolver.gd` (adyacentes de `Building.adjacent_cells()` transitables y libres; mínima distancia Chebyshev al punto de reunión, o menor y y luego menor x sin él; empate y→x) según `research.md` (Casilla de aparición determinista), y crear el aldeano con `Unit.create(state.new_id(), ...)` emitiendo `spawned` (FR-007, FR-008, FR-014)
- [x] T019 [US2] Reflejar en `src/ui/iso_map_view.gd` y en `src/ui/building_panel.gd` el nuevo aldeano y el avance de la cola tras `turn_resolved` (el nacido es seleccionable y recibe órdenes como los iniciales)

**Checkpoint**: ciclo completo encargar → pasar turnos → aparece; US1 y US2 probadas (MVP jugable).

---

## Phase 5: User Story 3 - Punto de reunión (P2)

**Goal**: con el centro urbano seleccionado, clic derecho fija un punto de reunión marcado; los aldeanos nuevos van allí o recolectan el recurso.

**Independent Test**: fijar el punto de reunión sobre un árbol, producir un aldeano y comprobar que recolecta madera sin órdenes.

### Tests de US3 (escribir primero; deben fallar)

- [x] T020 [P] [US3] `tests/test_rally_point.gd` (fijar): `set_rally_point` sobre casilla transitable guarda `rally` (`data-model.md Building.rally`); sobre casilla no transitable se redirige a la libre más cercana (empate y→x); sobre recurso guarda `resource_id` y `resource_type`; fuera del mapa, edificio inexistente o en resolución devuelve `false`; `clear_rally_point` lo borra; un nuevo punto solo afecta a los siguientes aldeanos (FR-009)
- [x] T021 [P] [US3] `tests/test_rally_point.gd` (efecto): nacido con `rally` casilla recibe orden `move`; con recurso recibe `gather` (SC-004); con recurso agotado va al más cercano del mismo tipo o queda inactivo; sin `rally` queda inactivo; varios nacidos con el mismo punto acaban en casillas distintas (FR-010, FR-014)

### Implementación de US3

- [x] T022 [US3] Implementar en `src/game_session.gd` `set_rally_point` y `clear_rally_point` según `contracts/game-session.md` (usa `Pathfinder.nearest_free` para casillas no transitables; emiten `state_changed`)
- [x] T023 [US3] Exponer/extraer `_next_resource` en `src/sim/turn_resolver.gd` y asignar al nacido la orden derivada de `rally` (`move`, `gather` o ninguna) según `research.md` (Orden inicial del nacido) (FR-010)
- [x] T024 [US3] Modificar `src/ui/selection_controller.gd` para que el clic derecho con el centro urbano seleccionado llame a `set_rally_point` (sobre recurso pasa `resource_id`) y `src/ui/iso_map_view.gd` para dibujar el marcador solo mientras esté seleccionado (FR-009)

**Checkpoint**: las tres historias funcionan; criterios de aceptación del issue cubiertos.

---

## Phase 6: Polish & Cross-Cutting

- [x] T025 [P] Ejecutar `godot --headless --import` y `godot --headless --script tests/run_tests.gd`: todo en verde, incluidos `test_production.gd` y `test_rally_point.gd`
- [x] T026 Recorrer la comprobación manual de `quickstart.md` (pasos 2–7) y anotar resultados en el PR
- [x] T027 [P] Actualizar `CREDITS.md` solo si se añadió algún recurso externo (el arte del panel y del marcador es propio; principio I)

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (T001)** → **Foundational (T002–T006)** → historias.
- **US1 (P1)** tras Foundational; **US2 (P1)** tras Foundational, necesita encargos de US1 para probarse por completo (T007–T010); **US3 (P2)** tras US2 (usa la aparición).
- **Polish** tras las historias deseadas.

### Dentro de cada historia

- Tests primero y fallando; luego `src/sim`, luego `GameSession`, luego UI.
- T003 antes de T004; T006 antes de T009; T009 antes de T010; T017 antes de T018; T018 antes de T023.
- `tests/test_production.gd` lo comparten T007, T008, T014 y T015: se escriben en secuencia (no [P] entre sí en la práctica del mismo archivo; sepárense en funciones `test_*` distintas).
- `src/sim/turn_resolver.gd` lo tocan T017, T018 y T023: en orden. `src/ui/selection_controller.gd` e `iso_map_view.gd` lo tocan T012 y T024.

### Oportunidades de paralelismo

- Foundational: T002, T003 y T005 en paralelo.
- US1: T007/T008 en paralelo; T011 en paralelo con T009–T010.
- US2: T014, T015 y T016 en paralelo.
- US3: T020 y T021 en paralelo.

## Parallel Example: Foundational

```text
T002 tests/test_game_data.gd
T003 data/units.json + data/buildings.json
T005 tests/test_serialization.gd
```

## Implementation Strategy

### MVP primero (US1 + US2)

1. Setup + Foundational.
2. US1: encargar/cancelar. Validar.
3. US2: aparición. Validar: ya se pueden producir aldeanos (el valor central del issue).
4. US3: punto de reunión (P2).
5. Polish y PR de `implement:`.

### Cobertura de criterios de aceptación del issue

| Criterio | Tareas |
|----------|--------|
| Encargar descuenta coste y entra en cola | T007, T009, T010, T011 |
| Aparece junto al centro urbano al pasar turnos | T014, T017, T018 |
| Punto de reunión (mover o recolectar) | T020, T021, T022, T023, T024 |
| Botón desactivado con el coste visible | T007, T011 |

## Notes

- [P] = archivos distintos, sin dependencias pendientes.
- Marca cada tarea `[x]` al terminarla y haz commit con `Txxx: ...`.
- No cambiar las reglas de 001; toda ampliación es compatible con sus guardados (FR-012).
