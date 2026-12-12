# Tasks: Granjas

**Input**: Documentos de diseño en `specs/005-granjas/` (spec.md, plan.md, research.md, data-model.md, contracts/game-session.md, quickstart.md)

**Prerequisitos**: plan.md, spec.md. Specs 001–004 ya fusionadas (se reutilizan `Building.can_build`, `_build`, `_depot`, `_walk`).

**Tests**: obligatorios (constitución, principio III): cada FR/SC y escenario tiene test en `tests/test_farms.gd` (runner propio en `tests/run_tests.gd`).

**Organización**: por historia de usuario. US1, US2 y US3 son las tres P1; el orden de entrega es US1 → US2 → US3 (US2 necesita una granja terminada; US3 necesita la orden `farm` de US2).

## Formato: `[ID] [P?] [Story] Descripción con ruta`

- **[P]**: paralelizable (archivos distintos, sin dependencias pendientes)
- **[Story]**: historia a la que pertenece (US1, US2, US3)
- Las tareas que implementan campos restringidos citan `data-model.md` y su `Entidad.campo`.

---

## Phase 1: Setup

**Propósito**: Preparar el terreno de tests.

- [x] T001 Crear `tests/test_farms.gd` (esqueleto con `extends BaseTest`, helper que crea una partida con madera y un molino/centro urbano terminado) y registrarlo en `tests/run_tests.gd` si el runner no lo descubre solo, siguiendo el patrón de `tests/test_depots.gd`

---

## Phase 2: Foundational (bloquea todas las historias)

**Propósito**: datos y tipos compartidos por las tres historias.

**⚠️ CRÍTICO**: ninguna historia puede empezar hasta completar esta fase.

- [x] T002 [P] Añadir en `src/sim/game_data.gd` los accesores `place_near(kind)`, `food_rate(kind)`, `workers(kind)` e `is_farm(kind)` y la validación de `Building.place_near` (array de tipos existentes sin repetidos), `Building.food_rate` y `Building.workers` (enteros ≥ 1, siempre juntos) según `data-model.md` (sección «Reglas»)
- [x] T003 [P] Añadir `TYPE_FARM = "farm"` en `src/sim/order.gd` (con `target_building_id`; comprobar que `to_dict()`/`from_dict()` ya lo serializan, `data-model.md` sección «Estado»)
- [x] T004 Añadir la entrada `farm` en `data/buildings.json`: `size [3,3]`, `cost {wood:60}`, `effort 3`, `max_builders = effort`, `population 0`, `buildable true`, y los campos `place_near ["town_center","mill"]`, `food_rate 2`, `workers 1` (citando `data-model.md` `Building.place_near`, `Building.food_rate`, `Building.workers`; valores provisionales) (depende de T002)
- [x] T005 [P] Test de datos en `tests/test_game_data.gd`: la granja carga con los valores de T004; se rechazan `place_near` con tipos inexistentes o repetidos, `food_rate`/`workers` < 1 y `food_rate` sin `workers` (FR-001, FR-011)

**Checkpoint**: la granja existe como dato válido; las historias pueden empezar.

---

## Phase 3: User Story 1 - Construir una granja en cualquier sitio (P1) 🎯 MVP

**Goal**: ordenar, pagar, construir y cancelar una granja 3×3 en cualquier zona válida (transitable).

**Independent Test**: con madera ≥ 60, se ordena una granja en una zona libre, se pasan 3 aldeano-turno y queda terminada; si se solapa con otro edificio se rechaza sin gastar madera.

### Tests de US1 ⚠️ (escribir primero, deben fallar)

- [x] T006 [P] [US1] En `tests/test_farms.gd`: coste exacto al ordenar (US1-1), acción desactivada/`can_build` rechazado sin madera (US1-2), rechazo `not_near_dropoff` sin gastar madera (US1-3, SC-004), rechazo por casilla ocupada/no transitable/con recurso/fuera del mapa (US1-4), adyacencia diagonal aceptada, molino en obra no cuenta, finalización con `built` y constructores inactivos (US1-5), cancelación con reembolso y casillas libres (US1-6, SC-005), varias granjas junto al mismo molino y solape en el mismo turno (edge cases), huella bloqueada desde que se ordena (FR-008), y granja terminada y productiva en < 10 turnos desde la orden (SC-001)

### Implementación de US1

- [x] T007 [US1] En `src/sim/building.gd`: `can_build` devuelve `not_near_dropoff` cuando `place_near` (`data-model.md` `Building.place_near`) no está vacío y no hay edificio `complete` de esos tipos con distancia Chebyshev ≤ 1 entre huellas; se evalúa tras las comprobaciones de límites/bloqueo y no gasta madera (research R5)
- [x] T008 [US1] En `src/game_session.gd`: propagar la razón `not_near_dropoff` en `can_build`/`order_build` (sin cambio de firma) y verificar que `order_help_build`/`cancel_construction` aceptan `farm`
- [x] T009 [P] [US1] En `src/ui/hud.gd`: texto en español del motivo `not_near_dropoff`; comprobar que «Construir granja — 60 madera» aparece desactivada sin madera (FR-003, FR-009)
- [x] T010 [P] [US1] En `src/ui/iso_map_view.gd`: dibujar la granja en obra con barra de progreso y la granja terminada libre (forma simple por código, tono propio; principio I)

**Checkpoint**: se puede construir y cancelar granjas; US1 demostrable de forma independiente.

---

## Phase 4: User Story 2 - Un aldeano cultiva la granja sin agotarla (P1)

**Goal**: un aldeano asignado produce comida cada turno, la deposita en el punto más cercano y repite indefinidamente.

**Independent Test**: asignar un aldeano a una granja terminada y resolver >100 turnos: las reservas de comida suben de forma continua y la granja sigue activa.

### Tests de US2 ⚠️

- [x] T011 [P] [US2] En `tests/test_farms.gd`: el aldeano camina al borde y empieza a producir (US2-1); acumula `food_rate` por turno (US2-2); con carga llena deposita en el depósito más cercano y vuelve (US2-3); ≥ 100 turnos sin agotarse con tasa exacta y comida depositada = producida (US2-4, SC-002, SC-005); granja sin ocupante no produce (US2-5); asignar a una obra sin terminar → `not_a_farm`; ruta bloqueada → `unreachable`; sin depósito conserva carga y orden y reintenta; carga de otro recurso se deposita antes de cultivar (R4); sin granjas bayas y depósitos idénticos (FR-012)

### Implementación de US2

- [x] T012 [US2] En `src/sim/turn_resolver.gd`: extraer el bloque de depósito de `_gather_unit` a una función común reutilizable (sin cambiar el comportamiento de 001–004; `tests/test_gathering.gd` y `tests/test_depots.gd` deben seguir pasando)
- [x] T013 [US2] En `src/sim/turn_resolver.gd`: implementar `_farm_unit` (caminar al borde con `_walk`, producir `min(food_rate, capacidad − carga)` una vez por turno según `data-model.md` `Building.food_rate`, depositar con `_depot(state, data, pos, "food")`, evento `gathered` con `resource_type "food"` y `resource_id -1`) y enrutar `Order.TYPE_FARM` desde `_process_unit` (depende de T003, T012). Comprobar que ningún consumidor del evento `gathered` (`game_session.gd`, `src/ui/`) busca el nodo de recurso con `resource_id -1`; si lo hace, ajustarlo
- [x] T014 [US2] En `src/game_session.gd`: `order_farm(unit_ids, building_id) -> Dictionary` con razones `resolving`, `not_a_farm` y `unreachable` (la parte de `farm_occupied` y el aldeano de menor id se completan en US3, T018)
- [x] T015 [P] [US2] En `src/ui/selection_controller.gd`: clic derecho con aldeano(s) seleccionados sobre una granja terminada llama a `GameSession.order_farm`
- [x] T016 [P] [US2] En `src/ui/hud.gd`: texto del motivo `not_a_farm` y `unreachable` para la orden de cultivo

**Checkpoint**: una granja produce comida de forma sostenida.

---

## Phase 5: User Story 3 - Solo un aldeano por granja (P1)

**Goal**: una granja admite un único trabajador; cualquier orden adicional se rechaza.

**Independent Test**: con una granja ocupada, un segundo aldeano recibe `farm_occupied` y solo produce el primero.

### Tests de US3 ⚠️

- [x] T017 [P] [US3] En `tests/test_farms.gd`: segundo aldeano rechazado con `farm_occupied` sin cambios (US3-1, SC-003); dos órdenes seguidas en el mismo turno de planificación: gana la primera emitida (US3-2); al cambiar de orden la granja queda libre y otro puede ocuparla (US3-3); reasignarse el mismo aldeano a la misma granja no cuenta como ocupación; con varios seleccionados solo se asigna el de menor id y devuelve `assigned_id`; un aldeano cultiva una sola granja a la vez

### Implementación de US3

- [x] T018 [US3] En `src/game_session.gd`: completar `order_farm` con `farm_occupied` (aldeanos distintos del solicitante con orden `farm` activa sobre la granja ≥ `workers`, `data-model.md` `Building.workers`) y con la selección del aldeano de menor id (research R2, contrato)
- [x] T019 [P] [US3] En `src/ui/hud.gd` el texto de `farm_occupied`; en `src/ui/iso_map_view.gd` el tono propio para la granja ocupada frente a la libre (US3-4, FR-009)

**Checkpoint**: las tres historias funcionan de forma independiente.

---

## Cambio de alcance (petición de Noe en el issue #21)

Noe reescribió el issue: la granja ya no exige molino o centro urbano cerca. Spec, plan, research, data-model, contrato y quickstart se han actualizado en consecuencia. Lo descrito en T006–T009 sobre `not_near_dropoff` y adyacencia queda **sustituido** por:

- La granja **se coloca en cualquier sitio** válido (libre, transitable, dentro del mapa): `place_near` se retira de `farm` (el mecanismo opcional sigue en `GameData`). La razón `not_near_dropoff` ya no se produce para la granja.
- La granja es **transitable** (`"walkable": true` en `data/buildings.json`, campo `Building.walkable` serializado). El solape con otros edificios se sigue rechazando con `blocked`.
- El aldeano cultiva **sobre sus casillas** (`Building.occupies`), no desde el borde.

- [x] T023 Implementar el cambio anterior en `src/sim/building.gd`, `src/sim/game_map.gd`, `src/sim/game_data.gd`, `src/sim/turn_resolver.gd`, `src/game_session.gd`, `src/ui/selection_controller.gd` y `data/buildings.json`, con tests en `tests/test_farms.gd` y `tests/test_game_data.gd`
- [x] T024 Una granja solo admite un aldeano cultivando (`farm_taken` en `order_farm`; el resolver cancela al de mayor id si hay duplicado); otros aldeanos pueden pasar por encima. Test en `tests/test_farms.gd`

---

## Phase 6: Polish y transversales

- [ ] T020 [P] Tests transversales: ampliar `tests/test_serialization.gd` (granja, obra y orden `farm` sobreviven a guardar/restaurar), `tests/test_determinism.gd` (misma semilla y órdenes con granjas → mismo estado, SC-006) y `tests/test_performance.gd` (turno con varias granjas activas < 2 s, SC-008)
- [ ] T021 [P] Actualizar `docs/` o README si lista edificios/órdenes (comprobar con grep de `mill`), y `CREDITS.md` solo si se añade algún recurso (no previsto)
- [ ] T022 Ejecutar `godot --headless --import` y `godot --headless --script tests/run_tests.gd`, corregir hasta que pasen, y validar manualmente `quickstart.md`

---

## Dependencias y orden de ejecución

- Setup (T001) → Foundational (T002–T005) → US1 → US2 → US3 → Polish.
- US1 solo depende de Foundational. US2 depende de una granja terminada (US1 para el test de extremo a extremo; los tests pueden montar la granja directamente en el estado) y de T003. US3 extiende `order_farm` de US2 (T014 → T018).
- Dentro de cada historia: tests (fallan) → simulación → sesión → UI.
- Mismo archivo, sin [P] entre sí: `turn_resolver.gd` (T012 → T013), `game_session.gd` (T008 → T014 → T018), `hud.gd` (T009, T016, T019 se aplican en secuencia aunque estén marcadas [P] por historia), `iso_map_view.gd` (T010 → T019).

## Ejemplo paralelo

```text
Foundational: T002 (game_data.gd) + T003 (order.gd); luego T004 y T005.
US1: T006 (tests) en paralelo con T009 (hud.gd) y T010 (iso_map_view.gd) tras T007/T008.
US2: T011 (tests) en paralelo con T015 (selection_controller.gd).
```

## Estrategia de implementación

- **MVP**: Setup + Foundational + US1 (granja construible y cancelable), seguida enseguida de US2, porque sin cultivo la granja no aporta comida.
- Entrega incremental: cada historia deja el juego arrancable y con los tests en verde (principio V).
- Un commit por tarea o grupo lógico, con el prefijo `Txxx:` (constitución).
